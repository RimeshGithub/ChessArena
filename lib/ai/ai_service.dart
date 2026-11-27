import 'dart:math';

import '../chess/models.dart';
import '../chess/move_validation.dart';
import 'ai_engine.dart';
import 'minimax_engine.dart';

/// The only place that knows *which* engine is in use.
///
/// To switch engines (e.g. a Stockfish wrapper), implement [ChessAiEngine] and
/// change the default below — or pass one in from `main.dart` / tests. The
/// board, the offline game rules and multiplayer never see the engine.
class AiService {
  AiService({
    ChessAiEngine? engine,
    Random? random,
    this.grace = const Duration(seconds: 5),
  })  : engine = engine ?? const MinimaxEngine(),
        _random = random ?? Random();

  final ChessAiEngine engine;
  final Random _random;

  /// Extra time allowed on top of the level's own thinking cap. The engine
  /// stops itself at [AiDifficulty.maxThinkMs]; this only has to cover
  /// starting the background isolate and handing the result back, which can
  /// take a moment on a slow phone.
  final Duration grace;

  /// Used when a level has no thinking cap (maxThinkMs <= 0).
  static const _noCapTimeout = Duration(minutes: 2);

  /// Returns a *legal* move for [AiRequest.sideToMove], or null if it has
  /// none (checkmate / stalemate).
  ///
  /// Whatever the engine says is re-checked against ChessArena's rules. If it
  /// fails, throws, or hangs, a quick shallow search (Easy level) is used
  /// instead of a blind random move, so the computer never blunders just
  /// because a device was slow. Only if that fails too is a random legal move
  /// played, so the game can never get stuck or break the rules.
  Future<AiMove?> chooseMove(AiRequest request) async {
    final cap = request.difficulty.maxThinkMs;
    final timeout =
        cap > 0 ? Duration(milliseconds: cap) + grace : _noCapTimeout;

    var move = await _ask(request, timeout);
    if (move != null && _isLegal(request, move)) return move;

    // Fallback 1: a fast, shallow search with the same engine.
    if (request.difficulty != AiDifficulty.easy) {
      final quick = AiRequest(
        board: request.board,
        sideToMove: request.sideToMove,
        difficulty: AiDifficulty.easy,
        positionCounts: request.positionCounts,
        seed: request.seed,
      );
      move = await _ask(quick, const Duration(seconds: 2));
      if (move != null && _isLegal(request, move)) return move;
    }

    // Fallback 2: any legal move.
    return _randomLegal(request);
  }

  Future<AiMove?> _ask(AiRequest request, Duration timeout) async {
    try {
      return await engine.chooseMove(request).timeout(timeout);
    } catch (_) {
      return null; // error or timeout
    }
  }

  bool _isLegal(AiRequest r, AiMove m) {
    final piece = r.board[m.from.row][m.from.col];
    if (piece == null || piece.color != r.sideToMove) return false;
    return getLegalMoves(r.board, m.from, r.sideToMove).contains(m.to);
  }

  AiMove? _randomLegal(AiRequest r) {
    final all = <AiMove>[];
    for (var row = 0; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        final p = r.board[row][col];
        if (p == null || p.color != r.sideToMove) continue;
        final from = Position(row, col);
        for (final to in getLegalMoves(r.board, from, r.sideToMove)) {
          all.add(AiMove(from, to));
        }
      }
    }
    return all.isEmpty ? null : all[_random.nextInt(all.length)];
  }
}