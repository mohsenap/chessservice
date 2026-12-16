const test = require("node:test");
const assert = require("node:assert/strict");
const { spawn } = require("node:child_process");
const { once } = require("node:events");
const { Chess } = require("chess.js");
const WebSocket = require("ws");

async function startLocal(t) {
  const host = "127.0.0.1";
  const port = process.env.TEST_PORT || "43127";
  const server = spawn(process.execPath, ["server.js", "-H", host, "-p", port],
    { stdio: ["ignore", "pipe", "inherit"] });
  t.after(() => server.kill());
  await new Promise((resolve, reject) => {
    server.once("exit", code => reject(new Error("Server exited " + code)));
    server.stdout.on("data", chunk => {
      if (chunk.toString().includes("> Ready on")) resolve();
    });
  });

  return `http://${host}:${port}`;
}

const live = process.argv.includes("--vercel");
const production = "https://chessservice.vercel.app";
test(`chess HTTP and multiplayer on ${live ? production : "localhost"}`, { timeout: 60000 }, async (t) => {
  const base = live ? production : await startLocal(t);
  const socketBase = base.replace(/^http/, "ws");
  const chess = new Chess();
  function logBody(label, body) {
    if (!live) return;
    let formatted;
    try {
      formatted = JSON.stringify(JSON.parse(body), null, 2);
    } catch {
      formatted = body;
    }
    console.log(`\n${label}\n${formatted}`);
  }
  async function post(command, data = {}, status = 200) {
    const url = `${base}/api/chess`;
    const body = JSON.stringify({ command, fen: chess.fen(), ...data });
    logBody(`POST ${url} request body`, body);
    const response = await fetch(url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body,
    });
    const raw = await response.text();
    logBody(`HTTP ${response.status} response for ${command}`, raw);
    const result = JSON.parse(raw);
    assert.equal(response.status, status, JSON.stringify(result));
    return result;
  }
  assert.deepEqual((await post("getmoves", { cellId: "e2" })).possibleCells.sort(), ["e3", "e4"]);
  assert.equal((await post("status")).isGameOver, false);
  await post("unknown", {}, 400);
  const result = await post("onmove", { depth: 3 });
  assert.ok(chess.move(result.bestMove));
  assert.equal(result.newStatus.turn, "b");

  async function connect(id) {
    const url = `${socketBase}/ws?game=chessfish&deviceId=${id}`;
    if (live) console.log(`\nConnecting to ${url}`);
    const client = new WebSocket(url, { handshakeTimeout: 15000 });
    if (live) client.on("message", raw => logBody(`WS response [${id}]`, raw.toString()));
    t.after(() => client.terminate());
    await once(client, "open");
    return {
      send(command, data = {}) {
        const body = JSON.stringify({ command, data });
        logBody(`WS request [${id}]`, body);
        client.send(body);
      },
      async receive(command) {
        const [raw] = await once(client, "message", { signal: AbortSignal.timeout(5000) });
        const event = JSON.parse(raw);
        assert.equal(event.command, command, raw.toString());
        return event.data;
      },
    };
  }
  const player1Id = crypto.randomUUID();
  const a = await connect(player1Id);
  const b = await connect(crypto.randomUUID());
  a.send("sendOnlineSuggestion");
  await a.receive("sendOnlineSuggestion");
  b.send("acceptPlay", { player1Id });
  const [accepted] = await Promise.all([a.receive("playRequestIsAccepted"), b.receive("acceptPlay")]);
  const gameSessionId = accepted.play.GameSessionId;
  a.send("choosePlayColor", { gameSessionId, color: "w" });
  await Promise.all([a.receive("startOnlinePlay"), b.receive("startOnlinePlay")]);
  const move = { gameSessionId, ply: 1, from: "e2", to: "e4" };
  b.send("newMove", move);
  await b.receive("error");
  a.send("newMove", move);
  const [first, second] = await Promise.all([a.receive("newMove"), b.receive("newMove")]);
  assert.deepEqual(first, second);
  chess.reset();
  chess.move("e4");
  a.send("deleteOnlinePlay", { gameSessionId });
  const deleted = await a.receive("deleteOnlinePlay");
  assert.equal(deleted.gameSessionId, gameSessionId);
  assert.equal(second.play.Fen, chess.fen());
});
