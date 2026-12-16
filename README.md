# Chess service

Use Node.js 24 and npm. Run these commands from the project directory.

    npm ci
    npm run build
    npm test
    npm start

Production defaults to port 3000. For development run npm run dev (port 4000).
Set PORT or pass --port to override. Use the custom server for WebSocket support.
The integration test starts and stops its own production server on loopback
port 43127 (override with TEST_PORT). Rebuild before testing code changes.

## HTTP

POST /api/chess with Content-Type application/json and a FEN position.

    {"command":"getmoves","cellId":"e2","fen":"rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"}

Use status for position flags or onmove for a Stockfish move with optional
depth (1 to 14). The imported handler reports elo and category but does
not configure the engine strength from elo.

## Multiplayer

Connect to ws://localhost:3000/ws?game=chessfish&deviceId=one&deviceName=Alice
with a distinct stable deviceId per player. Send JSON messages such as

    {"command":"sendOnlineSuggestion","data":{}}

The other player sends acceptPlay with player1Id. The first player sends
choosePlayColor with gameSessionId from play.GameSessionId and color w or b.
After startOnlinePlay, send newMove with gameSessionId, ply (starting at 1),
from and to. See service.test.js for a complete exchange.

Sessions live in memory in one Node process and disappear on restart.
Device IDs are client supplied and unauthenticated.

## Live integration test

Run `npm run testvercel` after `npm ci` to test https://chessservice.vercel.app
over HTTPS and WSS. No local build or server is needed. The test runs the same
checks as `npm test`, creates two temporary players with unique IDs, and
deletes the test game after the move.
