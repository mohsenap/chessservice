import { upgradeWebSocket } from "@vercel/functions";
import AppWebSocket from "../../../Framework/AppWebSocket";
import registerChessFish from "../../../Framework/AppWebSocket.ChessFish";

const socket = new AppWebSocket();
registerChessFish(socket);

export function GET(request) {
  return upgradeWebSocket(client => {
    socket.webSocketServer.emit("connection", client, request);
  });
}

