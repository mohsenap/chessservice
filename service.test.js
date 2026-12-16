const test = require("node:test");
const assert = require("node:assert/strict");
const { spawn } = require("node:child_process");
const { once } = require("node:events");
const { Chess } = require("chess.js");
const WebSocket = require("ws");

test("chess HTTP and multiplayer", { timeout: 60000 }, async (t) => {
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

  const chess = new Chess();
  async function post(command, data = {}, status = 200) {
    const response = await fetch(`http://${host}:${port}/api/chess`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ command, fen: chess.fen(), ...data }),
    });
    const result = await response.json();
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
    const client = new WebSocket(`ws://${host}:${port}/ws?game=chessfish&deviceId=${id}`);
    t.after(() => client.terminate());
    await once(client, "open");
    return {
      send(command, data = {}) { client.send(JSON.stringify({ command, data })); },
      async receive(command) {
        const [raw] = await once(client, "message", { signal: AbortSignal.timeout(5000) });
        const event = JSON.parse(raw);
        assert.equal(event.command, command, raw.toString());
        return event.data;
      },
    };
  }
  const a = await connect("one");
  const b = await connect("two");
  a.send("sendOnlineSuggestion");
  await a.receive("sendOnlineSuggestion");
  b.send("acceptPlay", { player1Id: "one" });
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
  assert.equal(second.play.Fen, chess.fen());
});
