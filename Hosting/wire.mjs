import { createServer } from "node:http";
import { WebSocket, WebSocketServer } from "ws";
import { assessQuarter, isQuarterReport, marketBulletin, wireProtocol } from "./market.mjs";

const wirePath = "/api/wire";
const configPath = "/api/config";
const configSource = "https://www.dropbox.com/scl/fi/0rke4n2kazff9ehmtcfpa/Glow6.json?rlkey=n6tbviwwgg9cmqhji9oidxp63&dl=1";
const maxConnections = 200;
const maxMessagesPerWindow = 40;
const messageWindowMs = 10_000;

export function createMarketWireServer({
  now = Date.now,
  bulletinPollMs = 2_000,
  heartbeatMs = 25_000,
  fetchResource = fetch
} = {}) {
  const server = createServer((request, response) => respondToHTTP(request, response, now(), fetchResource));
  const sockets = new WebSocketServer({ noServer: true, maxPayload: 4_096 });
  const sessions = new Map();
  let bulletinTimer;
  let heartbeatTimer;

  server.on("upgrade", (request, socket, head) => {
    if (pathOf(request) !== wirePath) {
      socket.end("HTTP/1.1 404 Not Found\r\nConnection: close\r\nContent-Length: 0\r\n\r\n");
      return;
    }
    if (sessions.size >= maxConnections) {
      socket.end("HTTP/1.1 503 Service Unavailable\r\nConnection: close\r\nContent-Length: 0\r\n\r\n");
      return;
    }
    sockets.handleUpgrade(request, socket, head, receiveConnection);
  });

  function receiveConnection(socket) {
    const session = {
      subscribed: false,
      responsive: true,
      subscriptionDeadline: Date.now() + heartbeatMs,
      sequence: -1,
      windowStartedAt: Date.now(),
      messagesInWindow: 0
    };
    sessions.set(socket, session);
    socket.on("message", (data, binary) => processMessage(socket, session, data, binary, now));
    socket.on("pong", () => { session.responsive = true; });
    socket.on("error", () => socket.terminate());
    socket.once("close", () => removeConnection(socket));

    if (sessions.size === 1) {
      bulletinTimer = setInterval(publishMarket, bulletinPollMs).unref();
      heartbeatTimer = setInterval(checkConnections, heartbeatMs).unref();
    }
  }

  function removeConnection(socket) {
    sessions.delete(socket);
    if (sessions.size === 0) {
      clearInterval(bulletinTimer);
      clearInterval(heartbeatTimer);
    }
  }

  function publishMarket() {
    const market = marketBulletin(now());
    for (const [socket, session] of sessions) {
      if (session.subscribed && session.sequence < market.sequence) {
        session.sequence = market.sequence;
        sendPacket(socket, { type: "market", ...market });
      }
    }
  }

  function checkConnections() {
    const timestamp = Date.now();
    for (const [socket, session] of sessions) {
      if (socket.readyState !== WebSocket.OPEN) continue;
      if (!session.subscribed && timestamp >= session.subscriptionDeadline) {
        socket.close(1008, "Subscription required");
      } else if (!session.responsive) {
        socket.terminate();
      } else {
        session.responsive = false;
        socket.ping();
      }
    }
  }

  return server;
}

function pathOf(request) {
  return request.url?.split("?", 1)[0];
}

function respondToHTTP(request, response, timestamp, fetchResource) {
  const path = pathOf(request);
  if (!["/api/health", "/api/market", wirePath, configPath].includes(path)) {
    writeJSON(response, 404, { error: "Route not found." });
    return;
  }
  if (request.method !== "GET") {
    writeJSON(response, 405, { error: "GET required." }, { Allow: "GET" });
    return;
  }
  if (path === wirePath) {
    writeJSON(response, 426, { error: "WebSocket upgrade required." }, { Upgrade: "websocket" });
    return;
  }
  if (path === "/api/health") {
    writeJSON(response, 200, { status: "ok", service: "crisislab-market-wire", protocol: wireProtocol });
    return;
  }
  if (path === configPath) {
    return serveConfig(response, fetchResource);
  }
  writeJSON(response, 200, { type: "market", ...marketBulletin(timestamp) });
}

async function serveConfig(response, fetchResource) {
  const signal = AbortSignal.timeout(10_000);
  let contents;
  try {
    const upstream = await fetchResource(configSource, { signal });
    if (!upstream.ok) {
      await upstream.body?.cancel();
      throw new Error("Glow6.json request failed.");
    }
    contents = await upstream.text();
    JSON.parse(contents);
  } catch {
    const timedOut = signal.aborted;
    writeJSON(response, timedOut ? 504 : 502, {
      error: timedOut ? "Glow6.json source timed out." : "Glow6.json is unavailable."
    });
    return;
  }
  writeJSONText(response, 200, contents);
}

function writeJSON(response, status, payload, headers = {}) {
  writeJSONText(response, status, JSON.stringify(payload), headers);
}

function writeJSONText(response, status, contents, headers = {}) {
  response.writeHead(status, {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
    ...headers
  });
  response.end(contents);
}

function processMessage(socket, session, data, binary, now) {
  if (exceedsMessageLimit(session, Date.now())) {
    socket.close(1008, "Message rate exceeded");
    return;
  }
  const packet = binary ? null : readPacket(data);
  switch (packet?.type) {
    case "subscribe":
      subscribe(socket, session, packet.protocol, now());
      break;
    case "ping":
      sendPacket(socket, { type: "pong" });
      break;
    case "quarter":
      reportQuarter(socket, session, packet);
      break;
    default:
      sendError(socket, "invalid_message", "Expected a subscribe, quarter, or ping message.");
  }
}

function exceedsMessageLimit(session, timestamp) {
  if (timestamp - session.windowStartedAt >= messageWindowMs) {
    session.windowStartedAt = timestamp;
    session.messagesInWindow = 0;
  }
  session.messagesInWindow += 1;
  return session.messagesInWindow > maxMessagesPerWindow;
}

function readPacket(data) {
  try {
    const packet = JSON.parse(data.toString());
    return packet != null && typeof packet === "object" && !Array.isArray(packet) ? packet : null;
  } catch {
    return null;
  }
}

function subscribe(socket, session, protocol, timestamp) {
  if (protocol !== wireProtocol) {
    sendError(socket, "unsupported_protocol", `Subscribe with protocol ${wireProtocol}.`);
    return;
  }
  const market = marketBulletin(timestamp);
  session.subscribed = true;
  session.sequence = market.sequence;
  sendPacket(socket, { type: "hello", protocol: wireProtocol, ...market });
}

function reportQuarter(socket, session, packet) {
  if (!session.subscribed) {
    sendError(socket, "subscription_required", "Subscribe before reporting a quarter.");
  } else if (isQuarterReport(packet)) {
    sendPacket(socket, assessQuarter(packet));
  } else {
    sendError(socket, "invalid_quarter", "Provide a scenario, quarter, growth and inflation.");
  }
}

function sendError(socket, code, message) {
  sendPacket(socket, { type: "error", code, message });
}

function sendPacket(socket, packet) {
  if (socket.readyState !== WebSocket.OPEN) return;
  if (socket.bufferedAmount > 16_384) {
    socket.terminate();
    return;
  }
  socket.send(JSON.stringify(packet));
}
