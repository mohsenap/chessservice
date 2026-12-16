export function GET() {
  return Response.json({ service: "chessservice", api: "POST /api/chess", commands: ["getmoves", "status", "onmove"], websocket: "/ws?game=chessfish&deviceId=YOUR_ID" });
}
