import 'package:chess_arena/chess/captured.dart';
import 'package:chess_arena/chess/initial_board.dart';
import 'package:chess_arena/chess/models.dart';
import 'package:chess_arena/chess/move_validation.dart';
import 'package:chess_arena/chess/notation.dart';
import 'package:flutter_test/flutter_test.dart';

Board play(Board b, String from, String to) {
  final n = copyBoard(b);
  final a = algebraicToPosition(from);
  final z = algebraicToPosition(to);
  n[z.row][z.col] = n[a.row][a.col];
  n[a.row][a.col] = null;
  return n;
}

void main() {
  test('white has 20 legal opening moves', () {
    final b = createInitialBoard();
    var total = 0;
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        final p = b[r][c];
        if (p != null && p.color == PieceColor.white) {
          total += getLegalMoves(b, Position(r, c), PieceColor.white).length;
        }
      }
    }
    expect(total, 20);
  });

  test("fool's mate is checkmate", () {
    var b = createInitialBoard();
    b = play(b, 'f2', 'f3');
    b = play(b, 'e7', 'e5');
    b = play(b, 'g2', 'g4');
    b = play(b, 'd8', 'h4');
    expect(isKingInCheck(b, PieceColor.white), isTrue);
    expect(isCheckmate(b, PieceColor.white), isTrue);
    expect(isStalemate(b, PieceColor.white), isFalse);
  });

  test('classic stalemate position', () {
    final s = List.generate(8, (_) => List<ChessPiece?>.filled(8, null));
    void put(String sq, PieceType t, PieceColor c) {
      final p = algebraicToPosition(sq);
      s[p.row][p.col] = ChessPiece(t, c);
    }

    put('h8', PieceType.king, PieceColor.black);
    put('f7', PieceType.queen, PieceColor.white);
    put('g6', PieceType.king, PieceColor.white);
    expect(isStalemate(s, PieceColor.black), isTrue);
    expect(isCheckmate(s, PieceColor.black), isFalse);
  });

  test('board JSON round-trips (web app compatible)', () {
    final back = boardFromJson(boardToJson(createInitialBoard()));
    expect(back[7][4]!.type, PieceType.king);
    expect(back[0][3]!.color, PieceColor.black);
    expect(back[4][4], isNull);
  });

  test('captured pieces account for promotion', () {
    final c = createInitialBoard();
    c[1][0] = null;
    c[0][0] = const ChessPiece(PieceType.queen, PieceColor.black);
    c[2][2] = const ChessPiece(PieceType.queen, PieceColor.black);
    expect(capturedPiecesOf(c, PieceColor.black), [PieceType.rook]);
  });

  test('algebraic notation', () {
    expect(positionToAlgebraic(const Position(7, 4)), 'e1');
    expect(algebraicToPosition('a8'), const Position(0, 0));
  });
}
