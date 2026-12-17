import assert from "node:assert/strict";
import { once } from "node:events";
import { test } from "node:test";
import { WebSocket } from "ws";
import { createMarketWireServer } from "../wire.mjs";

const inBounds = { type: "quarter", scenario: "recession", quarter: 1, growth: -2.5, inflation: 5.2 };
const requestID = "0fd8d7e8-7458-4934-9a9a-fa22ce7c4805";

async function localWire(t, options) {
  const server = createMarketWireServer(options);
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  const origin = `127.0.0.1:${server.address().port}`;
  const clients = [];
  t.after(async () => {
    await Promise.all(clients.map(async socket => {
      if (socket.readyState === WebSocket.CLOSED) return;
      const closed = once(socket, "close");
      socket.terminate();
      await closed;
    }));
    await new Promise(resolve => server.close(resolve));
  });
  return {
    origin: `http://${origin}`,
    async connect(path = "/api/wire") {
      const socket = new WebSocket(`ws://${origin}${path}`);
      clients.push(socket);
      await once(socket, "open");
      return socket;
    }
  };
}

async function receive(socket) {
  const [data] = await once(socket, "message", { signal: AbortSignal.timeout(3_000) });
  return JSON.parse(data.toString());
}

async function send(socket, value) {
  const message = receive(socket);
  socket.send(typeof value === "string" ? value : JSON.stringify(value));
  return message;
}

async function subscribe(socket) {
  return send(socket, { type: "subscribe", protocol: 1 });
}

test("liveness, latest market and upgrade-only routes", async t => {
  const wire = await localWire(t, { now: () => 60_000 });
  const [health, market, upgrade, missing, method] = await Promise.all([
    fetch(`${wire.origin}/api/health`),
    fetch(`${wire.origin}/api/market?version=1`),
    fetch(`${wire.origin}/api/wire`),
    fetch(`${wire.origin}/api/missing`),
    fetch(`${wire.origin}/api/health`, { method: "POST" })
  ]);
  assert.equal(health.status, 200);
  assert.equal(health.headers.get("cache-control"), "no-store");
  assert.deepEqual(await health.json(), { status: "ok", service: "crisislab-market-wire", protocol: 1 });
  assert.equal(market.status, 200);
  assert.equal((await market.json()).sequence, 1);
  assert.equal(upgrade.status, 426);
  assert.equal(missing.status, 404);
  assert.equal(method.status, 405);
  await assert.rejects(wire.connect("/api/missing"), /404/);
});

test("serves the current Dropbox JSON at /api/config and restricts it to GET", async t => {
  const document = '{ "url": "https://example.test/" }\n';
  let downloads = 0;
  const wire = await localWire(t, {
    fetchResource: async resource => {
      downloads += 1;
      const source = new URL(resource);
      assert.equal(source.hostname, "www.dropbox.com");
      assert.equal(source.searchParams.get("dl"), "1");
      return new Response(document, { headers: { "Content-Type": "application/binary" } });
    }
  });
  const endpoint = `${wire.origin}/api/config`;

  for (const alternate of ["/config", "/drop"]) {
    const missing = await fetch(`${wire.origin}${alternate}`);
    assert.equal(missing.status, 404);
  }

  const rejected = await fetch(endpoint, { method: "POST" });
  assert.equal(rejected.status, 405);
  assert.equal(rejected.headers.get("allow"), "GET");
  assert.equal(downloads, 0);

  const response = await fetch(endpoint);
  assert.equal(response.status, 200);
  assert.equal(response.headers.get("content-type"), "application/json; charset=utf-8");
  assert.equal(response.headers.get("cache-control"), "no-store");
  assert.equal(await response.text(), document);
  assert.equal(downloads, 1);
});

test("reports a bad Dropbox response as a gateway error", async t => {
  const sources = [new Response("<html>Unavailable</html>"), new Response(null, { status: 404 })];
  const wire = await localWire(t, { fetchResource: async () => sources.shift() });

  for (let attempt = 0; attempt < 2; attempt += 1) {
    const response = await fetch(`${wire.origin}/api/config`);
    assert.equal(response.status, 502);
    assert.deepEqual(await response.json(), { error: "Glow6.json is unavailable." });
  }
});

test("subscribers get current and subsequent bulletins across reconnects", async t => {
  let timestamp = 60_000;
  const wire = await localWire(t, { now: () => timestamp, bulletinPollMs: 10 });
  const connection = await wire.connect();
  const first = await subscribe(connection);
  assert.equal(first.type, "hello");
  assert.equal(first.protocol, 1);
  assert.equal(first.sequence, 1);
  assert.equal(first.pulse.title, "Energy inventories fall");

  const nextPacket = receive(connection);
  timestamp = 120_000;
  const next = await nextPacket;
  assert.equal(next.type, "market");
  assert.equal(next.sequence, 2);
  assert.notEqual(next.pulse.id, first.pulse.id);

  const secondConnection = await wire.connect();
  const latest = await subscribe(secondConnection);
  assert.deepEqual(latest.pulse, next.pulse);
});

test("validates inputs and acknowledges a quarter with the request ID", async t => {
  const wire = await localWire(t);
  const socket = await wire.connect();

  assert.equal((await send(socket, inBounds)).code, "subscription_required");
  assert.equal((await send(socket, { type: "subscribe", protocol: 7 })).code, "unsupported_protocol");
  assert.equal((await send(socket, "{")).code, "invalid_message");
  await subscribe(socket);
  assert.equal((await send(socket, { ...inBounds, quarter: -1 })).code, "invalid_quarter");
  assert.equal((await send(socket, { ...inBounds, growth: "2" })).code, "invalid_quarter");
  assert.equal((await send(socket, { ...inBounds, requestID: "unsupported" })).code, "invalid_quarter");

  const ack = await send(socket, { ...inBounds, requestID });
  assert.deepEqual(ack, {
    type: "ack",
    quarter: 1,
    requestID,
    assessment: "Output contracted while inflation remained elevated. Follow unemployment alongside output as the recession unfolds."
  });
  assert.deepEqual(await send(socket, { type: "ping" }), { type: "pong" });
});
