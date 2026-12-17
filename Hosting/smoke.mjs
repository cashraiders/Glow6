import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";

const endpoint = new URL(process.argv[2] ?? "ws://127.0.0.1:8888/api/wire");
const health = new URL("/api/health", endpoint);
health.protocol = endpoint.protocol === "wss:" ? "https:" : "http:";
const response = await fetch(health, { signal: AbortSignal.timeout(10_000) });
assert.equal(response.status, 200);
assert.equal((await response.json()).service, "crisislab-market-wire");

const requestID = randomUUID();
const socket = new WebSocket(endpoint);

try {
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error("Market Wire response timed out.")), 10_000);
    socket.addEventListener("close", () => {
      clearTimeout(timer);
      reject(new Error("Market Wire closed before the check completed."));
    }, { once: true });
    socket.addEventListener("error", () => {
      clearTimeout(timer);
      reject(new Error("Market Wire connection failed."));
    }, { once: true });
    socket.addEventListener("open", () => socket.send(JSON.stringify({ type: "subscribe", protocol: 1 })), { once: true });
    socket.addEventListener("message", event => {
      try {
        const packet = JSON.parse(event.data);
        if (packet.type === "hello") {
          assert.equal(packet.protocol, 1);
          assert.equal(typeof packet.pulse.title, "string");
          socket.send(JSON.stringify({ type: "quarter", scenario: "recession", quarter: 1, growth: -2, inflation: 5, requestID }));
        } else if (packet.type === "ack") {
          assert.equal(packet.requestID, requestID);
          assert.match(packet.assessment, /contracted/);
          socket.send(JSON.stringify({ type: "ping" }));
        } else if (packet.type === "pong") {
          clearTimeout(timer);
          resolve();
        } else if (packet.type === "error") {
          throw new Error(packet.message);
        }
      } catch (error) {
        clearTimeout(timer);
        reject(error);
      }
    });
  });
  console.log("Market Wire checks passed: health, subscription, quarter assessment, heartbeat.");
} finally {
  socket.close();
}
