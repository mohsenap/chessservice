import { Chess } from "chess.js";
import { StockfishPool } from "@se-oss/stockfish";
import { NextResponse } from "next/server";

// ============================================================
// SINGLE ENGINE POOL
// - Only 1 Stockfish instance ever runs
// - All requests queue on it (no CPU spikes from parallel searches)
// - Threads=1 so it can never use more than one CPU core
// ============================================================
const pool = new StockfishPool(1);
let poolReady = null;

async function ensurePoolReady() {
    if (!poolReady) {
        poolReady = (async () => {
            await pool.initialize();
            return true;
        })();
    }
    return poolReady;
}

// Track current ELO setting so we don't re-send setoption if unchanged
let currentElo = null;

function getEloCategory(elo) {
    if (!elo) return 'hard';
    if (elo < 1500) return 'easy';
    if (elo >= 1500 && elo <= 1999) return 'medium';
    if (elo >= 2000 && elo <= 2499) return 'hard';
    if (elo >= 2500) return 'master';
    return 'hard';
}

async function configureEngine(engine, targetElo) {
    // Clamp ELO to valid Stockfish range
    const clampedElo = Math.max(1320, Math.min(3190, targetElo));

    // Only re-apply if ELO changed (avoids unnecessary UCI chatter)
    if (currentElo === clampedElo) return clampedElo;

    // CRITICAL: limit CPU to 1 thread and memory to 16 MB
    await engine.send(`setoption name Threads value 1`);
    await engine.send(`setoption name Hash value 16`);
    await engine.send(`setoption name MultiPV value 1`);

    // ELO limiting
    await engine.send(`setoption name UCI_LimitStrength value true`);
    await engine.send(`setoption name UCI_Elo value ${clampedElo}`);

    currentElo = clampedElo;
    return clampedElo;
}

export async function POST(request) {
    const body = await request.json();
    const { command, cellId, fen, depth, elo } = body;
    console.log(body);
    if (command === "getmoves") {
        return handleMovesFor(cellId, fen);
    }
    else if (command === "onmove") {
        return getStockfishMove(fen, depth || 15, elo);
    }
    else if (command === "status") {
        return Response.json(getGameStatus(fen));
    }
    return Response.json({ error: "Unknown command" }, { status: 400 });
}

function handleMovesFor(cellId, fen) {
    if (!fen) {
        return Response.json({ error: "FEN position is required" }, { status: 400 });
    }

    if (!cellId || !cellId.match(/^[a-h][1-8]$/)) {
        return Response.json(
            {
                error: "Invalid cell format. Use algebraic notation (e.g., 'e2', 'g1', 'a8')",
            },
            { status: 400 }
        );
    }

    const chess = new Chess(fen);
    const piece = chess.get(cellId);

    if (!piece) {
        return Response.json({
            fromCell: cellId,
            possibleCells: [],
            count: 0,
            error: `No piece found at ${cellId}`,
        });
    }

    const originalTurn = chess.turn();
    let movesFromCell = [];

    if (piece.color === originalTurn) {
        const allMoves = chess.moves({ verbose: true });
        movesFromCell = allMoves.filter((m) => m.from === cellId);
    } else {
        const tempFen = chess.fen();
        const tempChess = new Chess(tempFen);
        const forcedFen = tempFen.replace(
            originalTurn === "w" ? "w" : "b",
            piece.color === "w" ? "w" : "b"
        );
        tempChess.load(forcedFen);
        const allMoves = tempChess.moves({ verbose: true });
        movesFromCell = allMoves.filter((m) => m.from === cellId);
    }

    const possibleCells = movesFromCell.map((m) => m.to);

    return Response.json({
        possibleCells: possibleCells
    });
}

async function getStockfishMove(fen, depth = 15, elo = null) {
    if (!fen) {
        return Response.json({ error: "FEN position is required" }, { status: 400 });
    }

    const safeDepth = Math.min(Math.max(parseInt(depth) || 15, 1), 14);

    let engine = null;
    try {
        await ensurePoolReady();
        engine = await pool.acquire();

        const category = getEloCategory(elo);
        // Note: ELO config removed for now — add back once analyze works

        fen = fixFen(fen);
        const status = getGameStatus(fen);

        if (status.isCheckmate) {
            return Response.json({
                bestMove: "",
                status: status,
                newStatus: null,
                requestedElo: elo,
                category: category,
            });
        }

        console.log("[7] starting analyze with depth:", safeDepth);
        // Pass depth as a NUMBER, not an object
        const analysis = await engine.analyze(fen, safeDepth);
        console.log("[8] analyze done:", analysis);

        const bestMove = analysis.bestmove;
        const newFen = applyMoveToFEN(fen, bestMove);
        const newStatus = getGameStatus(newFen);

        return Response.json({
            bestMove: bestMove,
            status: status,
            newStatus: newStatus,
            requestedElo: elo,
            category: category,
        });
    } catch (error) {
        console.error("Stockfish error:", error);
        return Response.json(
            { error: "Failed to get move from Stockfish" },
            { status: 500 }
        );
    } finally {
        if (engine) {
            try {
                pool.release(engine);
            } catch (e) {
                console.error("Failed to release engine:", e);
            }
        }
    }
}

function getGameStatus(fen) {
    if (!fen) {
        return { error: "FEN position is required" };
    }

    try {
        const chess = new Chess(fen);

        return {
            isCheckmate: chess.isCheckmate(),
            isGameOver: chess.isGameOver(),
            isCheck: chess.inCheck(),
            isStalemate: chess.isStalemate(),
            isDraw: chess.isDraw(),
            isInsufficientMaterial: chess.isInsufficientMaterial(),
            isThreefoldRepetition: chess.isThreefoldRepetition(),
            turn: chess.turn(),
        };
    } catch (error) {
        console.error("Checkmate detection error:", error);
        return {
            error: "Invalid FEN position",
            isCheckmate: false,
        };
    }
}

function applyMoveToFEN(fen, move) {
    if (move === "" || (typeof move === "string" && move.indexOf("none") > -1)) {
        return fen;
    }
    const chess = new Chess(fen);
    const result = chess.move(move);

    if (!result) {
        return fen;
    }

    return chess.fen();
}

function fixFen(fen) {
    let parts = fen.split(' ');
    let placement = parts[0];
    let castling = parts[2];
    let enPassant = parts[3] || '-';

    // === FIX 1: piece placement ===
    let ranks = placement.split('/');
    let fixedRanks = [];

    for (let rank of ranks) {
        let expanded = '';
        for (let char of rank) {
            if (char >= '0' && char <= '9') {
                expanded += '.'.repeat(parseInt(char));
            } else {
                expanded += char;
            }
        }

        if (expanded.length !== 8) {
            if (expanded.length < 8) {
                expanded += '.'.repeat(8 - expanded.length);
            } else {
                expanded = expanded.substring(0, 8);
            }
        }

        let compressed = '';
        let dotCount = 0;
        for (let char of expanded) {
            if (char === '.') {
                dotCount++;
            } else {
                if (dotCount > 0) {
                    compressed += dotCount;
                    dotCount = 0;
                }
                compressed += char;
            }
        }
        if (dotCount > 0) {
            compressed += dotCount;
        }
        fixedRanks.push(compressed);
    }

    parts[0] = fixedRanks.join('/');
    let fixedPlacement = parts[0];

    // === FIX 2: castling rights ===
    let whiteKingIndex = fixedPlacement.indexOf('K');
    if (whiteKingIndex !== -1) {
        let whiteKingFile = whiteKingIndex % 8;
        let whiteKingRank = Math.floor(whiteKingIndex / 8);

        if (whiteKingFile !== 4 || whiteKingRank !== 7) {
            castling = castling.replace(/K/g, '').replace(/Q/g, '');
        }
    }

    let blackKingIndex = fixedPlacement.indexOf('k');
    if (blackKingIndex !== -1) {
        let blackKingFile = blackKingIndex % 8;
        let blackKingRank = Math.floor(blackKingIndex / 8);

        if (blackKingFile !== 4 || blackKingRank !== 0) {
            castling = castling.replace(/k/g, '').replace(/q/g, '');
        }
    }

    parts[2] = castling || '-';
    parts[3] = enPassant;

    while (parts.length < 6) {
        parts.push('-');
    }

    return parts.join(' ');
}