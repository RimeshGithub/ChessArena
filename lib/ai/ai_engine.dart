import '../chess/models.dart';

/// How strong the computer plays.
///
/// Strength comes from search depth, a thinking-time cap, and a deliberate
/// "sloppiness" margin: the engine may pick any move whose score is within
/// [mistakeMarginCp] centipawns of the best one, which makes the weaker levels
/// play human-like, imperfect (but always legal) chess.
///
/// **Fast and slow devices.** [maxDepth] is only a *ceiling*. The engine
/// searches one ply deeper at a time and stops as soon as [maxThinkMs] is
/// used up, playing the best move from the deepest search it finished. A fast
/// PC therefore reaches the full depth (and plays at full strength), while a
/// slow phone simply stops a ply or two earlier and still answers in time.
enum AiDifficulty {
  beginner('Novice', 'Makes frequent mistakes', 1, 3000, 350, 0.25),
  easy('Easy', 'Sees simple tactics', 2, 3000, 110, 0.0),
  medium('Medium', 'A solid club player', 4, 8000, 25, 0.0),
  hard('Hard', 'Plans several moves ahead', 6, 10000, 5, 0.0),
  expert('Expert', 'Searches deep and plays precisely', 8, 15000, 0, 0.0);

  const AiDifficulty(
    this.label,
    this.description,
    this.maxDepth,
    this.maxThinkMs,
    this.mistakeMarginCp,
    this.randomMoveChance,
  );

  final String label;
  final String description;

  /// Deepest search (in plies).
  final int maxDepth;

  /// Hard cap on thinking time in milliseconds; the best move found so far is
  /// played. A value of 0 or less means "no time limit" (depth decides).
  final int maxThinkMs;

  /// Any root move scoring within this many centipawns of the best may be
  /// chosen at random.
  final int mistakeMarginCp;

  /// Chance of ignoring the search entirely and playing a random legal move.
  final double randomMoveChance;
}

/// A move chosen by an engine, in ChessArena board coordinates.
class AiMove {
  const AiMove(this.from, this.to, {this.score = 0, this.depth = 0});
  final Position from;
  final Position to;

  /// Evaluation in centipawns from the engine's point of view (informational).
  final int score;

  /// Depth that was fully searched (informational).
  final int depth;

  @override
  String toString() => 'AiMove($from -> $to, score $score, depth $depth)';
}

/// Everything an engine needs to pick a move. Contains only plain data, so it
/// can be sent to a background isolate.
class AiRequest {
  const AiRequest({
    required this.board,
    required this.sideToMove,
    required this.difficulty,
    this.positionCounts = const {},
    this.seed,
  });

  final Board board;
  final PieceColor sideToMove;
  final AiDifficulty difficulty;

  /// How many times each earlier position (see `positionKey`) has occurred in
  /// this game. Lets the engine avoid — or seek — a threefold repetition.
  final Map<String, int> positionCounts;

  /// Fixes the random choices (tests); null means truly random.
  final int? seed;
}

/// The single seam between the app and "a chess brain".
///
/// The game screen and controller only ever talk to this interface. To swap in
/// another engine (for example a Stockfish wrapper) implement it and change
/// one line in `ai_service.dart`; the board, rules and multiplayer code are
/// untouched.
abstract class ChessAiEngine {
  String get name;

  /// Picks a move for [AiRequest.sideToMove], or null when it has no legal
  /// move. Must only return moves that are legal under ChessArena's rules.
  Future<AiMove?> chooseMove(AiRequest request);
}