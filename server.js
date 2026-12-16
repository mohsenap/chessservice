const { createServer } = require("http");
const next = require("next");
const AppWebSocket = require("./Framework/AppWebSocket");
const registerChessFish = require("./Framework/AppWebSocket.ChessFish");

const args = process.argv.slice(2);
const getOption = (longName, shortName) => {
  const index = args.findIndex((arg) => arg === longName || arg === shortName);
  return index === -1 ? undefined : args[index + 1];
};
const dev = args.includes("--dev");
const port = Number(
  getOption("--port", "-p") || process.env.PORT || (dev ? 4000 : 3000)
);
const hostname =
  getOption("--hostname", "-H") || process.env.HOSTNAME || "0.0.0.0";

const app = next({ dev, hostname, port });
const handle = app.getRequestHandler();

async function startServer() {
  await app.prepare();

  const server = createServer((request, response) => {
    handle(request, response);
  });
  const webSocket = new AppWebSocket(server);
  registerChessFish(webSocket);

  server.listen(port, hostname, () => {
    console.log(`> Ready on http://${hostname}:${port}`);
    console.log(`> WebSocket available at ws://${hostname}:${port}/ws`);
  });
}

startServer().catch((error) => {
  console.error("Failed to start the application server:", error);
  process.exitCode = 1;
});
