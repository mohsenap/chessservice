const { WebSocket, WebSocketServer } = require("ws");

class AppWebSocket {
  constructor(server, { path = "/ws" } = {}) {
    this.server = server;
    this.path = path;
    this.webSocketServer = new WebSocketServer({ noServer: true });
    this.clients = new Map();
    this.games = new Map();
    this.nextClientId = 1;
    this.onlinePlays = [];
    this.nextOnlinePlayId = 1;
    this.handleUpgrade = this.handleUpgrade.bind(this);

    this.server?.on("upgrade", this.handleUpgrade);
    this.webSocketServer.on("connection", (client, request) => {
      const url = new URL(request.url || "/", "http://localhost");
      const game = url.searchParams.get("game") || "";
      this.clients.set(client, {
        game,
        id: url.searchParams.get("deviceId") || `player-${this.nextClientId++}`,
        name: url.searchParams.get("deviceName") || "",
        ranking: url.searchParams.get("ranking") || "",
      });
      this.handleGameConnection(game, client);
      this.logOnlineClients();

      client.on("message", (message) => {
        this.handleMessage(client, message);
      });
      client.on("close", () => {
        const player = this.clients.get(client);
        if (player) this.handleGameDisconnection(player.game, client);
        this.clients.delete(client);
        this.logOnlineClients();
      });
      client.on("error", (error) => {
        console.error("WebSocket client error:", error);
      });
    });
    this.webSocketServer.on("error", (error) => {
      console.error("WebSocket server error:", error);
    });
  }

  handleUpgrade(request, socket, head) {
    const pathname = new URL(request.url || "/", "http://localhost").pathname;
    if (pathname !== this.path) return;

    this.webSocketServer.handleUpgrade(request, socket, head, (client) => {
      this.webSocketServer.emit("connection", client, request);
    });
  }

  registerGame(name, game) {
    if (typeof name !== "string" || name.length === 0) {
      throw new TypeError("A game name is required.");
    }
    if (
      !game ||
      typeof game.handleConnection !== "function" ||
      typeof game.handleMessage !== "function" ||
      typeof game.handleDisconnection !== "function"
    ) {
      throw new TypeError(
        "Game " +
          name +
          " must implement connection, message, and disconnection handlers."
      );
    }
    if (this.games.has(name)) {
      throw new Error("A WebSocket game is already registered as " + name + ".");
    }
    this.games.set(name, game);
    return game;
  }

  handleMessage(client, message) {
    const rawMessage = message.toString();

    let request;
    try {
      request = JSON.parse(rawMessage);
    } catch (error) {
      console.error("Invalid JSON received from WebSocket client:", error.message);
      this.send(client, "error", { message: "Message must be valid JSON." });
      return;
    }

    if (!request || typeof request !== "object" || Array.isArray(request)) {
      console.error("Invalid WebSocket message; expected a JSON object.");
      this.send(client, "error", { message: "Message must be a JSON object." });
      return;
    }
    console.log("WebSocket command received:", request.command);

    const data =
      request.data &&
      typeof request.data === "object" &&
      !Array.isArray(request.data)
        ? request.data
        : {};
    const player = this.clients.get(client);
    if (!player) {
      this.send(client, "error", { message: "Client is not registered." });
      return;
    }

    const game = this.games.get(player.game);
    if (!game) {
      this.send(client, "error", {
        message: "Unsupported game: " + (player.game || "(missing game)"),
      });
      return;
    }
    game.handleMessage(client, request.command, data);
  }

  handleGameConnection(gameName, client) {
    const game = this.games.get(gameName);
    if (game) game.handleConnection(client);
  }

  handleGameDisconnection(gameName, client) {
    const game = this.games.get(gameName);
    if (game) game.handleDisconnection(client);
  }

  send(client, command, data) {
    if (client.readyState === WebSocket.OPEN) {
      client.send(JSON.stringify({ command, data }));
    }
  }

  getOnlinePlayerCount(game) {
    return [...this.clients.entries()].filter(
      ([client, player]) =>
        client.readyState === WebSocket.OPEN && player.game === game
    ).length;
  }

  logOnlineClients() {
    console.log("Online WebSocket clients:", [...this.clients.values()]);
  }

  close() {
    this.server?.off("upgrade", this.handleUpgrade);
    this.webSocketServer.close();
  }
}

module.exports = AppWebSocket;

