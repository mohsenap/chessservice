const { WebSocket } = require("ws");
const { randomUUID } = require("node:crypto");
const { Chess } = require("chess.js");

const INITIAL_CHESS_FEN = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";
const TAKEBACK_REQUEST_TIMEOUT_MS = 30000;
const ONLINE_PLAY_RETENTION_MS = 3 * 60 * 60 * 1000;

class ChessFishGame {
  constructor(socket) {
    this.socket = socket;
    this.chessFishPlayers = new Map();
    this.OnlinePlays = [];
  }

  handleConnection(client) {
    this.initializeChessFishPlayer(client);
  }

  handleMessage(client, command, data) {
    this.handleChessFishCommand(client, command, data);
  }

  handleDisconnection(client) {
    const player = this.socket.clients.get(client);
    if (player) {
      this.cancelChessFishTakebackRequests(player.id);
      const hasOtherConnection = [...this.socket.clients.entries()].some(
        ([otherClient, otherPlayer]) =>
          otherClient !== client &&
          otherClient.readyState === WebSocket.OPEN &&
          otherPlayer.id === player.id
      );
      if (!hasOtherConnection) this.markChessFishPlayerDisconnected(player.id);
    }
    this.removePendingChessFishPlays(client);
    this.chessFishPlayers.delete(client);
  }

  sendRecoverableChessFishPlay(client) {
    this.pruneExpiredChessFishPlays();
    const player = this.socket.clients.get(client);
    if (!player) return;

    const play = this.OnlinePlays
      .filter(
        (candidate) =>
          candidate.Player1Accepted &&
          candidate.Player2Accepted &&
          (candidate.Player1Id === player.id || candidate.Player2Id === player.id)
      )
      .sort((left, right) => right.LastMoveTime - left.LastMoveTime)[0] || null;

    this.socket.send(client, "getRecoverableOnlinePlay", {
      play,
      retentionMs: ONLINE_PLAY_RETENTION_MS,
    });
  }

  resumeChessFishPlay(client, gameSessionId) {
    const play = this.findChessFishPlay(client, gameSessionId);
    const player = this.socket.clients.get(client);
    if (!play || !player) {
      this.socket.send(client, "error", {
        command: "resumeOnlinePlay",
        message: "The previous online play is unavailable or has expired.",
      });
      return;
    }

    this.setChessFishPlayerInGame(play, player.id, true);
    this.socket.send(client, "resumeOnlinePlay", {
      gameSessionId: play.GameSessionId,
      play,
    });
  }

  deleteChessFishPlay(client, gameSessionId) {
    const play = this.findChessFishPlay(client, gameSessionId);
    const player = this.socket.clients.get(client);
    if (!play || !player) {
      this.socket.send(client, "error", {
        command: "deleteOnlinePlay",
        message: "The previous online play is unavailable or has expired.",
      });
      return;
    }

    this.OnlinePlays = this.OnlinePlays.filter(
      (candidate) => candidate.GameSessionId !== play.GameSessionId
    );
    const event = {
      gameSessionId: play.GameSessionId,
      playerId: player.id,
      playerName: player.name,
    };
    this.sendChessFishOpponentEvent(play, player.id, "onlinePlayDeleted", event);
    this.socket.send(client, "deleteOnlinePlay", event);
  }

  markChessFishPlayerLeft(client, gameSessionId) {
    const play = this.findChessFishPlay(client, gameSessionId);
    const player = this.socket.clients.get(client);
    if (!play || !player) return;
    this.setChessFishPlayerInGame(play, player.id, false);
  }

  setChessFishPlayerInGame(play, playerId, isInGame) {
    const presenceKey =
      playerId === play.Player1Id ? "Player1InGame" : "Player2InGame";
    const wasInGame = Boolean(play[presenceKey]);
    play[presenceKey] = isInGame;
    if (wasInGame === isInGame) return;

    const playerName =
      playerId === play.Player1Id ? play.Player1Name : play.Player2Name;
    if (isInGame) {
      this.sendChessFishOpponentEvent(play, playerId, "playerReturnedToGame", {
        gameSessionId: play.GameSessionId,
        playerId,
        playerName,
        play,
      });
      return;
    }

    this.sendChessFishOpponentEvent(play, playerId, "playerLeftPlay", {
      gameSessionId: play.GameSessionId,
      playerId,
      playerName,
      message: `بازیکن ${playerName || "حریف"} از بازی خارج شد. تا سه ساعت پس از آخرین حرکت می‌توانید بازی را ادامه دهید.`,
    });
  }

  markChessFishPlayerDisconnected(playerId) {
    for (const play of this.OnlinePlays) {
      if (
        !play.Player1Accepted ||
        !play.Player2Accepted ||
        (play.Player1Id !== playerId && play.Player2Id !== playerId)
      ) {
        continue;
      }

      const presenceKey =
        playerId === play.Player1Id ? "Player1InGame" : "Player2InGame";
      if (!play[presenceKey]) continue;
      play[presenceKey] = false;
      const playerName =
        playerId === play.Player1Id ? play.Player1Name : play.Player2Name;
      this.sendChessFishOpponentEvent(play, playerId, "playerConnectionLost", {
        gameSessionId: play.GameSessionId,
        playerId,
        playerName,
        message: `ارتباط بازیکن ${playerName || "حریف"} قطع شد. تا سه ساعت پس از آخرین حرکت می‌توانید به بازی بازگردید.`,
      });
    }
  }

  sendChessFishOpponentEvent(play, playerId, command, data) {
    const opponentId =
      playerId === play.Player1Id ? play.Player2Id : play.Player1Id;
    for (const [recipient, recipientPlayer] of this.socket.clients.entries()) {
      if (
        recipient.readyState === WebSocket.OPEN &&
        recipientPlayer.id === opponentId
      ) {
        this.socket.send(recipient, command, data);
      }
    }
  }

  pruneExpiredChessFishPlays() {
    const now = Date.now();
    const expired = this.OnlinePlays.filter(
      (play) =>
        play.Player1Accepted &&
        play.Player2Accepted &&
        now - play.LastMoveTime > ONLINE_PLAY_RETENTION_MS
    );
    if (expired.length === 0) return;

    const expiredIds = new Set(expired.map((play) => play.GameSessionId));
    this.OnlinePlays = this.OnlinePlays.filter(
      (play) => !expiredIds.has(play.GameSessionId)
    );
    for (const play of expired) {
      this.sendChessFishPlayEvent(play, "onlinePlayExpired", {
        gameSessionId: play.GameSessionId,
      });
    }
  }

  initializeChessFishPlayer(client) {
    this.chessFishPlayers.set(client, {
      ReadyToPlay: false,
    });
  }

  handleChessFishCommand(client, command, data) {
    const player = this.socket.clients.get(client);
    const state = this.chessFishPlayers.get(client);
    if (!player || !state) {
      this.socket.send(client, "error", { message: "ChessFish player is not initialized." });
      return;
    }

    switch (command) {
      case "connected":
        this.socket.send(client, "connected", {
          player: this.getChessFishPlayer(client),
        });
        break;
      case "getOnlinePlayersCount":
        this.socket.send(client, command, {
          count: this.socket.getOnlinePlayerCount("chessfish"),
        });
        break;
      case "getOnlinePlayRequest":
        this.socket.send(client, "getOnlinePlayRequest", {
          players: this.getChessFishRequests(),
        });
        break;
      case "setNameForPlayer":
        if (typeof data.name !== "string") {
          this.socket.send(client, "error", {
            message: "data.name must be a string.",
          });
          return;
        }
        player.name = data.name;
        this.socket.send(client, "setNameForPlayer", {
          player: this.getChessFishPlayer(client),
        });
        this.socket.logOnlineClients();
        break;
      case "sendOnlineSuggestion":
        state.ReadyToPlay = true;
        this.socket.send(client, "sendOnlineSuggestion", {
          player: this.getChessFishPlayer(client),
        });
        this.socket.logOnlineClients();
        break;
      case "cancelSuggestion":
        if (this.isInChessFishPlay(player.id)) {
          this.socket.send(client, "error", {
            message: "A play request is already being accepted.",
          });
          return;
        }
        state.ReadyToPlay = false;
        this.socket.send(client, "cancelSuggestion", {
          player: this.getChessFishPlayer(client),
          players: this.getChessFishRequests(),
        });
        this.socket.logOnlineClients();
        break;
      case "acceptPlay":
        this.acceptChessFishPlay(client, data.player1Id);
        break;
      case "choosePlayColor":
        this.chooseChessFishPlayColor(client, data.gameSessionId, data.color);
        break;
      case "getOnlinePlayState":
        this.sendChessFishPlayState(client, data.gameSessionId);
        break;
      case "getRecoverableOnlinePlay":
        this.sendRecoverableChessFishPlay(client);
        break;
      case "resumeOnlinePlay":
        this.resumeChessFishPlay(client, data.gameSessionId);
        break;
      case "deleteOnlinePlay":
        this.deleteChessFishPlay(client, data.gameSessionId);
        break;
      case "playerLeftPlay":
        this.markChessFishPlayerLeft(client, data.gameSessionId);
        break;
      case "newMove":
        this.handleChessFishMove(client, data);
        break;
      case "sendMessage":
        this.handleChessFishMessage(client, data);
        break;
      case "requestTakeback":
        this.handleChessFishTakebackRequest(client, data);
        break;
      case "respondTakeback":
        this.handleChessFishTakebackResponse(client, data);
        break;
      default:
        console.warn("Unknown ChessFish WebSocket command received:", command);
        this.socket.send(client, "error", {
          message: `Unknown command: ${command}`,
        });
    }
  }

  getChessFishPlayer(client) {
    const player = this.socket.clients.get(client);
    const state = this.chessFishPlayers.get(client);
    return player && state ? { ...player, ...state } : null;
  }

  getChessFishRequests() {
    return [...this.chessFishPlayers.entries()]
      .filter(
        ([client, state]) =>
          client.readyState === WebSocket.OPEN && state.ReadyToPlay
      )
      .map(([client]) => this.getChessFishPlayer(client));
  }

  acceptChessFishPlay(player2Client, player1Id) {
    const player2 = this.socket.clients.get(player2Client);
    if (typeof player1Id !== "string" || player1Id.length === 0) {
      this.socket.send(player2Client, "error", {
        message: "data.player1Id must identify the requested player.",
      });
      return;
    }

    const player1Client = [...this.chessFishPlayers.keys()].find(
      (client) => this.socket.clients.get(client)?.id === player1Id
    );
    if (
      !player1Client ||
      player1Client === player2Client ||
      this.socket.clients.get(player1Client)?.id === player2?.id
    ) {
      this.socket.send(player2Client, "error", {
        message: "You cannot accept your own request or an unavailable request.",
      });
      return;
    }

    const player1 = this.socket.clients.get(player1Client);
    const player1State = this.chessFishPlayers.get(player1Client);
    if (!player2 || !player1 || !player1State || !player1State.ReadyToPlay) {
      this.socket.send(player2Client, "error", {
        message: "The requested player is no longer available.",
      });
      return;
    }
    if (
      this.isInChessFishPlay(player1.id) ||
      this.isInChessFishPlay(player2.id)
    ) {
      this.socket.send(player2Client, "error", {
        message: "One of these players already has a pending play request.",
      });
      return;
    }

    const play = {
      Player1Id: player1.id,
      Player2Id: player2.id,
      Player1Color: "",
      Player2Color: "",
      GameSessionId: randomUUID(),
      Moves: [],
      Turn: "w",
      Fen: INITIAL_CHESS_FEN,
      Messages: [],
      Player1Name: player1.name,
      Player1Ranking: player1.ranking,
      Player2Name: player2.name,
      Player2Ranking: player2.ranking,
      Player1Accepted: false,
      Player2Accepted: true,
      LastMoveTime: Date.now(),
      PendingTakeback: null,
      Player1InGame: false,
      Player2InGame: false,
    };
    this.OnlinePlays.push(play);
    player1State.ReadyToPlay = false;
    this.chessFishPlayers.get(player2Client).ReadyToPlay = false;

    this.socket.send(player2Client, "acceptPlay", {
      player: this.getChessFishPlayer(player2Client),
      play,
      players: this.getChessFishRequests(),
    });
    this.socket.send(player1Client, "playRequestIsAccepted", {
      play,
      player2: this.getChessFishPlayer(player2Client),
    });
    this.socket.logOnlineClients();
  }

  chooseChessFishPlayColor(player1Client, gameSessionId, color) {
    if (
      typeof gameSessionId !== "string" ||
      (color !== "w" && color !== "b")
    ) {
      this.socket.send(player1Client, "error", {
        message: "A valid gameSessionId and color ('w' or 'b') are required.",
      });
      return;
    }

    const play = this.OnlinePlays.find(
      (candidate) => candidate.GameSessionId === gameSessionId
    );
    const player1 = this.socket.clients.get(player1Client);
    if (!play || !player1 || play.Player1Id !== player1.id) {
      this.socket.send(player1Client, "error", {
        message: "This play request is unavailable or belongs to another player.",
      });
      return;
    }
    if (!play.Player2Accepted || play.Player1Accepted) {
      this.socket.send(player1Client, "error", {
        message: "This play request is not waiting for your color choice.",
      });
      return;
    }

    play.Player1Color = color;
    play.Player2Color = color === "w" ? "b" : "w";
    play.Player1Name = player1.name;
    play.Player1Ranking = player1.ranking;
    const player2Client = [...this.socket.clients.entries()].find(
      ([, candidate]) => candidate.id === play.Player2Id
    )?.[0];
    const player2 = player2Client ? this.socket.clients.get(player2Client) : null;
    if (!player2) {
      this.socket.send(player1Client, "error", {
        message: "The accepting player's profile is unavailable.",
      });
      return;
    }
    play.Player2Name = player2.name;
    play.Player2Ranking = player2.ranking;
    play.Player1Accepted = true;
    play.LastMoveTime = Date.now();
    play.Player1InGame = true;
    play.Player2InGame = true;

    if (!player2Client || player2Client.readyState !== WebSocket.OPEN) {
      this.OnlinePlays = this.OnlinePlays.filter(
        (candidate) => candidate !== play
      );
      this.socket.send(player1Client, "error", {
        message: "The accepting player disconnected before the game started.",
      });
      return;
    }

    const data = { play };
    this.socket.send(player1Client, "startOnlinePlay", data);
    this.socket.send(player2Client, "startOnlinePlay", data);
  }

  findChessFishPlay(client, gameSessionId) {
    this.pruneExpiredChessFishPlays();
    const player = this.socket.clients.get(client);
    if (
      !player ||
      typeof gameSessionId !== "string" ||
      gameSessionId.length === 0
    ) {
      return null;
    }
    const play = this.OnlinePlays.find(
      (candidate) =>
        candidate.GameSessionId === gameSessionId &&
        candidate.Player1Accepted &&
        candidate.Player2Accepted &&
        (candidate.Player1Id === player.id || candidate.Player2Id === player.id)
    );
    return play || null;
  }

  sendChessFishPlayState(client, gameSessionId) {
    const play = this.findChessFishPlay(client, gameSessionId);
    if (!play) {
      this.socket.send(client, "error", {
        command: "getOnlinePlayState",
        message: "The online play is unavailable for this player.",
      });
      return;
    }
    this.setChessFishPlayerInGame(play, this.socket.clients.get(client).id, true);
    this.socket.send(client, "getOnlinePlayState", {
      gameSessionId: play.GameSessionId,
      serverTime: Date.now(),
      play,
    });
  }

  handleChessFishMove(client, data) {
    const play = this.findChessFishPlay(client, data.gameSessionId);
    const player = this.socket.clients.get(client);
    if (!play || !player) {
      this.socket.send(client, "error", {
        command: "newMove",
        message: "The online play is unavailable for this player.",
      });
      return;
    }
    this.expireChessFishTakebackRequest(play);
    if (play.PendingTakeback) {
      this.socket.send(client, "error", {
        command: "newMove",
        message: "A takeback request is awaiting a response.",
      });
      return;
    }
    if (
      !Number.isInteger(data.ply) ||
      data.ply !== play.Moves.length + 1 ||
      typeof data.from !== "string" ||
      typeof data.to !== "string" ||
      !/^[a-h][1-8]$/.test(data.from) ||
      !/^[a-h][1-8]$/.test(data.to) ||
      (data.promotion !== undefined &&
        data.promotion !== "" &&
        !["q", "r", "b", "n"].includes(data.promotion))
    ) {
      this.socket.send(client, "error", {
        command: "newMove",
        message: "The move data is invalid or out of sequence.",
      });
      return;
    }

    const playerColor =
      player.id === play.Player1Id ? play.Player1Color : play.Player2Color;
    if (playerColor !== play.Turn) {
      this.socket.send(client, "error", {
        command: "newMove",
        message: "It is not your turn.",
      });
      return;
    }

    let chess;
    let legalMove;
    try {
      chess = new Chess(play.Fen || INITIAL_CHESS_FEN);
      if (chess.isGameOver()) {
        this.socket.send(client, "error", {
          command: "newMove",
          message: "The chess game is already over.",
        });
        return;
      }
      legalMove = chess.move({
        from: data.from,
        to: data.to,
        ...(data.promotion ? { promotion: data.promotion } : {}),
      });
    } catch (error) {
      console.error("Failed to validate ChessFish move:", error.message);
      this.socket.send(client, "error", {
        command: "newMove",
        message: "The move could not be validated.",
      });
      return;
    }
    if (!legalMove) {
      this.socket.send(client, "error", {
        command: "newMove",
        message: "The move is not legal.",
      });
      return;
    }

    const timestamp = Date.now();
    const move = {
      ply: data.ply,
      from: legalMove.from,
      to: legalMove.to,
      promotion: legalMove.promotion || "",
      fen: chess.fen(),
      playerId: player.id,
      playerName: player.name,
      color: playerColor,
      timestamp,
    };
    play.Moves.push(move);
    play.Fen = move.fen;
    play.Turn = chess.turn();
    play.LastMoveTime = timestamp;

    const response = {
      gameSessionId: play.GameSessionId,
      serverTime: timestamp,
      move,
      play,
    };
    for (const [recipient, recipientPlayer] of this.socket.clients.entries()) {
      if (
        recipient.readyState === WebSocket.OPEN &&
        (recipientPlayer.id === play.Player1Id ||
          recipientPlayer.id === play.Player2Id)
      ) {
        this.socket.send(recipient, "newMove", response);
      }
    }
  }

  handleChessFishTakebackRequest(client, data) {
    const play = this.findChessFishPlay(client, data.gameSessionId);
    const player = this.socket.clients.get(client);
    if (!play || !player) {
      this.socket.send(client, "error", {
        command: "requestTakeback",
        message: "The online play is unavailable for this player.",
      });
      return;
    }
    this.expireChessFishTakebackRequest(play);
    if (play.PendingTakeback) {
      this.socket.send(client, "error", {
        command: "requestTakeback",
        message: "A takeback request is already being handled.",
        requestId: play.PendingTakeback.requestId,
      });
      return;
    }
    if (play.Moves.length === 0) {
      this.socket.send(client, "error", {
        command: "requestTakeback",
        message: "There is no move to take back.",
      });
      return;
    }

    const recipientId =
      player.id === play.Player1Id ? play.Player2Id : play.Player1Id;
    const recipient = [...this.socket.clients.entries()].find(
      ([candidate, candidatePlayer]) =>
        candidate.readyState === WebSocket.OPEN &&
        candidatePlayer.id === recipientId
    );
    if (!recipient) {
      this.socket.send(client, "error", {
        command: "requestTakeback",
        message: "The opponent is not connected.",
      });
      return;
    }

    const requestId = randomUUID();
    const pending = {
      requestId,
      requesterId: player.id,
      requesterName: player.name,
      recipientId,
      ply: play.Moves.length,
      requestedAt: Date.now(),
    };
    play.PendingTakeback = pending;
    this.socket.send(client, "takebackRequestSent", {
      gameSessionId: play.GameSessionId,
      requestId,
      recipientName: recipient[1].name,
    });
    this.socket.send(recipient[0], "takebackRequested", {
      gameSessionId: play.GameSessionId,
      requestId,
      playerId: player.id,
      playerName: player.name,
      ply: pending.ply,
    });

    const timeout = setTimeout(() => {
      if (
        !play.PendingTakeback ||
        play.PendingTakeback.requestId !== requestId
      ) {
        return;
      }
      play.PendingTakeback = null;
      this.sendChessFishPlayEvent(play, "takebackRequestExpired", {
        gameSessionId: play.GameSessionId,
        requestId,
      });
    }, TAKEBACK_REQUEST_TIMEOUT_MS);
    if (typeof timeout.unref === "function") timeout.unref();
  }

  handleChessFishTakebackResponse(client, data) {
    const play = this.findChessFishPlay(client, data.gameSessionId);
    const player = this.socket.clients.get(client);
    if (!play || !player) {
      this.socket.send(client, "error", {
        command: "respondTakeback",
        requestId: data.requestId,
        message: "The online play is unavailable for this player.",
      });
      return;
    }
    if (
      typeof data.requestId !== "string" ||
      data.requestId.length === 0 ||
      typeof data.accepted !== "boolean"
    ) {
      this.socket.send(client, "error", {
        command: "respondTakeback",
        requestId: data.requestId,
        message: "A request ID and boolean acceptance value are required.",
      });
      return;
    }

    this.expireChessFishTakebackRequest(play);
    const pending = play.PendingTakeback;
    if (!pending || pending.requestId !== data.requestId) {
      this.socket.send(client, "error", {
        command: "respondTakeback",
        requestId: data.requestId,
        message: "The takeback request is no longer active.",
      });
      return;
    }
    if (pending.recipientId !== player.id) {
      this.socket.send(client, "error", {
        command: "respondTakeback",
        requestId: data.requestId,
        message: "Only the requested opponent can answer this takeback.",
      });
      return;
    }
    if (pending.ply !== play.Moves.length) {
      play.PendingTakeback = null;
      this.sendChessFishPlayEvent(play, "takebackRequestExpired", {
        gameSessionId: play.GameSessionId,
        requestId: pending.requestId,
      });
      return;
    }

    if (!data.accepted) {
      play.PendingTakeback = null;
      this.sendChessFishPlayEvent(play, "takebackRejected", {
        gameSessionId: play.GameSessionId,
        requestId: pending.requestId,
        playerName: player.name,
      });
      return;
    }

    const previousMove =
      play.Moves.length > 1 ? play.Moves[play.Moves.length - 2] : null;
    const restoredFen = previousMove ? previousMove.fen : INITIAL_CHESS_FEN;
    let restoredChess;
    try {
      restoredChess = new Chess(restoredFen);
    } catch (error) {
      console.error("Could not restore the previous ChessFish position:", error.message);
      this.socket.send(client, "error", {
        command: "respondTakeback",
        requestId: pending.requestId,
        message: "The previous position could not be restored.",
      });
      return;
    }

    play.Moves.pop();
    play.Fen = restoredFen;
    play.Turn = restoredChess.turn();
    play.LastMoveTime = Date.now();
    play.PendingTakeback = null;
    this.sendChessFishPlayEvent(play, "takebackResolved", {
      gameSessionId: play.GameSessionId,
      requestId: pending.requestId,
      playerId: player.id,
      serverTime: play.LastMoveTime,
      play,
    });
  }

  expireChessFishTakebackRequest(play) {
    const pending = play.PendingTakeback;
    if (
      !pending ||
      Date.now() - pending.requestedAt < TAKEBACK_REQUEST_TIMEOUT_MS
    ) {
      return false;
    }
    play.PendingTakeback = null;
    this.sendChessFishPlayEvent(play, "takebackRequestExpired", {
      gameSessionId: play.GameSessionId,
      requestId: pending.requestId,
    });
    return true;
  }

  sendChessFishPlayEvent(play, command, data) {
    for (const [recipient, recipientPlayer] of this.socket.clients.entries()) {
      if (
        recipient.readyState === WebSocket.OPEN &&
        (recipientPlayer.id === play.Player1Id ||
          recipientPlayer.id === play.Player2Id)
      ) {
        this.socket.send(recipient, command, data);
      }
    }
  }

  cancelChessFishTakebackRequests(playerId) {
    for (const play of this.OnlinePlays) {
      const pending = play.PendingTakeback;
      if (
        !pending ||
        (pending.requesterId !== playerId && pending.recipientId !== playerId)
      ) {
        continue;
      }
      play.PendingTakeback = null;
      this.sendChessFishPlayEvent(play, "takebackRequestCancelled", {
        gameSessionId: play.GameSessionId,
        requestId: pending.requestId,
      });
    }
  }

  handleChessFishMessage(client, data) {
    const play = this.findChessFishPlay(client, data.gameSessionId);
    const player = this.socket.clients.get(client);
    if (!play || !player) {
      this.socket.send(client, "error", {
        command: "sendMessage",
        message: "The online play is unavailable for this player.",
      });
      return;
    }
    if (typeof data.message !== "string") {
      this.socket.send(client, "error", {
        command: "sendMessage",
        message: "data.message must be a string.",
      });
      return;
    }
    const text = data.message.trim();
    if (text.length === 0 || text.length > 500) {
      this.socket.send(client, "error", {
        command: "sendMessage",
        message: "Messages must contain 1 to 500 characters.",
      });
      return;
    }

    const message = {
      id: randomUUID(),
      playerId: player.id,
      playerName: player.name,
      color:
        player.id === play.Player1Id ? play.Player1Color : play.Player2Color,
      text,
      timestamp: Date.now(),
    };
    play.Messages.push(message);
    if (play.Messages.length > 100) {
      play.Messages.splice(0, play.Messages.length - 100);
    }

    const response = {
      gameSessionId: play.GameSessionId,
      message,
    };
    for (const [recipient, recipientPlayer] of this.socket.clients.entries()) {
      if (
        recipient.readyState === WebSocket.OPEN &&
        (recipientPlayer.id === play.Player1Id ||
          recipientPlayer.id === play.Player2Id)
      ) {
        this.socket.send(recipient, "newMessage", response);
      }
    }
  }

  isInChessFishPlay(playerId) {
    return this.OnlinePlays.some(
      (play) =>
        (play.Player1Id === playerId || play.Player2Id === playerId) &&
        (!play.Player1Accepted || !play.Player2Accepted)
    );
  }

  removePendingChessFishPlays(client) {
    const player = this.socket.clients.get(client);
    if (!player) return;
    const pendingPlays = this.OnlinePlays.filter(
      (play) =>
        !play.Player1Accepted &&
        (play.Player1Id === player.id || play.Player2Id === player.id)
    );
    const pendingSessionIds = new Set(
      pendingPlays.map((play) => play.GameSessionId)
    );
    const otherPlayerIds = new Set(
      pendingPlays.map((play) =>
        play.Player1Id === player.id ? play.Player2Id : play.Player1Id
      )
    );
    for (const play of pendingPlays) {
      if (play.Player2Id !== player.id) continue;
      const requesterClient = [...this.socket.clients.entries()].find(
        ([, candidate]) => candidate.id === play.Player1Id
      )?.[0];
      const requesterState = requesterClient
        ? this.chessFishPlayers.get(requesterClient)
        : null;
      if (requesterState) requesterState.ReadyToPlay = true;
    }
    this.OnlinePlays = this.OnlinePlays.filter(
      (play) => !pendingSessionIds.has(play.GameSessionId)
    );
    for (const [otherClient, otherPlayer] of this.socket.clients.entries()) {
      if (
        otherClient !== client &&
        otherClient.readyState === WebSocket.OPEN &&
        otherPlayerIds.has(otherPlayer.id)
      ) {
        this.socket.send(otherClient, "playRequestCancelled", {
          gameSessionIds: [...pendingSessionIds],
          player: this.getChessFishPlayer(otherClient),
        });
      }
    }
  }

}

module.exports = function registerChessFish(socket) {
  socket.registerGame("chessfish", new ChessFishGame(socket));
};
