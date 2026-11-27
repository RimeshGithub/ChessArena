import 'package:flutter/material.dart';

import '../chess/captured.dart';
import '../chess/models.dart';
import '../theme/app_theme.dart';
import 'chess_piece_view.dart';

/// Name plate shown above/below the board, with captured pieces and a
/// pulsing dot when it's that player's turn.
class PlayerBar extends StatelessWidget {
  const PlayerBar({
    super.key,
    required this.name,
    required this.color,
    required this.board,
    required this.isTurn,
    required this.isYou,
    this.clock,
    this.startBoard,
    this.online,
    this.offlineNote,
  });

  final String name;
  final PieceColor color;
  final Board board;
  final bool isTurn;
  final bool isYou;

  /// The position the game started from; null for the standard start. Used
  /// so custom boards show the right captured pieces.
  final Board? startBoard;

  /// Online status of this player in a live online game: true = online,
  /// false = offline, null = don't show a status (local / computer games,
  /// spectators, games not yet running).
  final bool? online;

  /// Extra text next to "Offline", e.g. the seconds left before forfeit.
  final String? offlineNote;

  /// Countdown shown at the right edge in timed games (null when untimed).
  final Widget? clock;

  @override
  Widget build(BuildContext context) {
    // Pieces of the *opponent's* colour that this player has captured.
    final captured = capturedPiecesOf(board, color.opposite, startBoard: startBoard);
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isTurn ? AppColors.gold : AppColors.outline,
          width: isTurn ? 1.8 : 1,
        ),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: color == PieceColor.white
                    ? const Color(0xFFF1F5F9)
                    : const Color(0xFF0B1220),
                child: Text(
                  initial,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: color == PieceColor.white
                        ? const Color(0xFF0B1220)
                        : Colors.white,
                  ),
                ),
              ),
              if (online != null)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: online! ? AppColors.emerald : AppColors.ruby,
                      border: Border.all(color: AppColors.surface, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Flexible(
            flex: 0,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: clock == null ? 160 : 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isYou ? '$name (You)' : name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted),
                      children: [
                        TextSpan(text: color.label),
                        if (online != null)
                          TextSpan(
                            text: online!
                                ? '  ·  Online'
                                : '  ·  Offline'
                                    '${offlineNote == null ? '' : ' $offlineNote'}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color:
                                  online! ? AppColors.emerald : AppColors.ruby,
                            ),
                          ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              // Scales down instead of wrapping, so the bar keeps its height.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final t in captured)
                      Align(
                        widthFactor: 0.62,
                        heightFactor: 1.0,
                        child:
                            PieceGlyph(type: t, color: color.opposite, size: 26),
                      ),
                    if (captured.isNotEmpty) const SizedBox(width: 10),
                  ],
                ),
              ),
            ),
          ),
          if (clock != null) ...[
            const SizedBox(width: 8),
            clock!,
          ] else if (isTurn)
            const _PulseDot(),
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.gold,
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withValues(alpha: 0.2 + 0.5 * _c.value),
              blurRadius: 4 + 10 * _c.value,
              spreadRadius: 1 + 3 * _c.value,
            ),
          ],
        ),
      ),
    );
  }
}
