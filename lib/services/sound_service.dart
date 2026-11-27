import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../chess/models.dart';
import '../chess/move_validation.dart';

enum MoveSound { move, capture, check, checkmate, promote, castle }

/// Plays the short chess sound effects (move / capture / check).
///
/// Failures are swallowed: a missing audio device must never break a game.
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  /// Flip to mute every effect.
  final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  static const _prefKey = 'sound_enabled';

  /// Restores the saved on/off choice. Call once at startup.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      enabled.value = prefs.getBool(_prefKey) ?? true;
    } catch (_) {}
  }

  Future<void> setEnabled(bool value) async {
    enabled.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, value);
    } catch (_) {}
  }

  // A small pool so rapid moves (e.g. AI replying instantly) can overlap.
  static const _poolSize = 3;
  final List<AudioPlayer> _pool = [];
  int _next = 0;
  Future<void>? _initFuture;

  static const _assets = {
    MoveSound.move: 'sounds/move.mp3',
    MoveSound.capture: 'sounds/capture.mp3',
    MoveSound.check: 'sounds/check.mp3',
    MoveSound.checkmate: 'sounds/checkmate.mp3',
    MoveSound.promote: 'sounds/promote.mp3',
    MoveSound.castle: 'sounds/castle.mp3',
  };

  Future<void> _init() => _initFuture ??= _doInit();

  Future<void> _doInit() async {
    try {
      for (var i = 0; i < _poolSize; i++) {
        final p = AudioPlayer();
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
        _pool.add(p);
      }
    } catch (e) {
      debugPrint('SoundService init failed: $e');
    }
  }

  /// Does the slow first-time work at app start (creating the players,
  /// copying the assets out of the bundle, waking the audio backend with a
  /// silent play) so the very first real move sounds instantly.
  Future<void> warmUp() async {
    try {
      await _init();
      await AudioCache.instance.loadAll(_assets.values.toList());
      for (final p in _pool) {
        await p.setVolume(0);
        await p.play(AssetSource(_assets[MoveSound.move]!));
        await p.stop();
        await p.setVolume(1);
      }
    } catch (e) {
      debugPrint('SoundService warm-up failed: $e');
    }
  }

  Future<void> play(MoveSound sound) async {
    if (!enabled.value) return;
    try {
      await _init();
      if (_pool.isEmpty) return;
      final p = _pool[_next];
      _next = (_next + 1) % _pool.length;
      await p.stop();
      await p.play(AssetSource(_assets[sound]!));
    } catch (e) {
      debugPrint('SoundService play failed: $e');
    }
  }

  /// Works out which sound (if any) the change from [before] to [after]
  /// deserves. [sideToMove] is the side that moves next (so the opponent of
  /// whoever just moved). Returns null when the board did not change by a
  /// single move (new game, reset, position reload), so those stay silent.
  ///
  /// Priority: checkmate > promotion > castling > check > capture > move.
  static MoveSound? soundForChange(
    Board before,
    Board after, {
    required PieceColor sideToMove,
  }) {
    final mover = sideToMove.opposite;
    var changed = 0;
    var piecesBefore = 0;
    var piecesAfter = 0;
    var moverPawnsBefore = 0;
    var moverPawnsAfter = 0;
    Position? kingFrom;
    Position? kingTo;
    for (var r = 0; r < before.length; r++) {
      for (var c = 0; c < before[r].length; c++) {
        final a = before[r][c];
        final b = after[r][c];
        if (a != null) piecesBefore++;
        if (b != null) piecesAfter++;
        if (a?.type == PieceType.pawn && a?.color == mover) moverPawnsBefore++;
        if (b?.type == PieceType.pawn && b?.color == mover) moverPawnsAfter++;
        if (a?.type != b?.type || a?.color != b?.color) {
          changed++;
          if (a?.type == PieceType.king && a?.color == mover && b == null) {
            kingFrom = Position(r, c);
          }
          if (b?.type == PieceType.king && b?.color == mover && a == null) {
            kingTo = Position(r, c);
          }
        }
      }
    }
    // A normal move changes 2 squares, en passant 3, castling 4.
    if (changed < 2 || changed > 4) return null;
    if (piecesAfter > piecesBefore) return null;

    if (isCheckmate(after, sideToMove)) return MoveSound.checkmate;
    if (moverPawnsAfter < moverPawnsBefore) return MoveSound.promote;
    if (kingFrom != null &&
        kingTo != null &&
        kingFrom.row == kingTo.row &&
        (kingTo.col - kingFrom.col).abs() == 2) {
      return MoveSound.castle;
    }
    if (isKingInCheck(after, sideToMove)) return MoveSound.check;
    return piecesAfter < piecesBefore ? MoveSound.capture : MoveSound.move;
  }
}