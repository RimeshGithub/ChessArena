import 'models.dart';

const _initialCounts = {
  PieceType.pawn: 8,
  PieceType.rook: 2,
  PieceType.knight: 2,
  PieceType.bishop: 2,
  PieceType.queen: 1,
  PieceType.king: 1,
};

const _order = [
  PieceType.queen,
  PieceType.rook,
  PieceType.bishop,
  PieceType.knight,
  PieceType.pawn,
];

/// Pieces of [color] that are no longer on the board (i.e. captured),
/// derived from the position alone. Promotions are accounted for so a
/// promoted pawn isn't shown as captured.
///
/// [startBoard] is the position the game began from; leave it null for the
/// standard start. Custom boards can hold any number of pieces, so counts are
/// measured against what that board actually began with.
List<PieceType> capturedPiecesOf(Board board, PieceColor color,
    {Board? startBoard}) {
  final initialCounts = startBoard == null
      ? _initialCounts
      : _countsOf(startBoard, color);
  final current = {for (final t in PieceType.values) t: 0};
  for (final row in board) {
    for (final p in row) {
      if (p != null && p.color == color) current[p.type] = current[p.type]! + 1;
    }
  }

  var promotions = 0;
  for (final t in const [
    PieceType.rook,
    PieceType.knight,
    PieceType.bishop,
    PieceType.queen,
  ]) {
    final extra = current[t]! - initialCounts[t]!;
    if (extra > 0) promotions += extra;
  }

  final result = <PieceType>[];
  for (final t in _order) {
    var missing = initialCounts[t]! - current[t]!;
    if (t == PieceType.pawn) missing -= promotions;
    for (var i = 0; i < missing; i++) {
      result.add(t);
    }
  }
  return result;
}

Map<PieceType, int> _countsOf(Board board, PieceColor color) {
  final counts = {for (final t in PieceType.values) t: 0};
  for (final row in board) {
    for (final p in row) {
      if (p != null && p.color == color) counts[p.type] = counts[p.type]! + 1;
    }
  }
  return counts;
}
