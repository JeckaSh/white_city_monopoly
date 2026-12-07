import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../../../domain/models/player.dart';
import '../view_models/game_view_model.dart';
import 'board_layout_geometry.dart';

class PlayerTokenComponent extends PositionComponent {
  PlayerTokenComponent({
    required this.playerId,
    required this.viewModel,
  }) : super(
          size: Vector2.all(42),
          anchor: Anchor.center,
        );

  final String playerId;
  final GameViewModel viewModel;

  Offset? _currentOffset;
  Offset? _startOffset;
  Offset? _targetOffset;
  double _hopProgress = 1.0;
  double _hopDuration = 0.36;
  double _hopArcHeight = 16.0;
  double _auraTime = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _auraTime += dt;

    final player = viewModel.playerById(playerId);
    if (player == null || player.isBankrupt) return;

    final coLocated = viewModel.players
        .where(
          (p) =>
              !p.isBankrupt &&
              p.position == player.position &&
              (player.position != 10 || p.inJail == player.inJail),
        )
        .toList(growable: false);
    final slotIndex = max(0, coLocated.indexWhere((p) => p.id == playerId));
    final desired = BoardLayoutGeometry.tokenAnchor(
      tileIndex: player.position,
      inJail: player.inJail,
      slotIndex: slotIndex,
      slotCount: coLocated.length,
    );

    if (_currentOffset == null) {
      _currentOffset = desired;
      _targetOffset = desired;
      _startOffset = desired;
      position.setValues(desired.dx, desired.dy);
      return;
    }

    if (_targetOffset == null || (_targetOffset! - desired).distance > 1.0) {
      _startOffset = _currentOffset;
      _targetOffset = desired;
      final dist = (_targetOffset! - _startOffset!).distance;
      // Longer smooth flight for cross-board jumps (e.g. going to Guardhouse),
      // calm deliberate step for adjacent tiles.
      if (dist > 240) {
        _hopDuration = 0.72;
        _hopArcHeight = 28.0;
      } else {
        _hopDuration = 0.35;
        _hopArcHeight = 15.0;
      }
      _hopProgress = 0.0;
    }

    if (_hopProgress < 1.0) {
      _hopProgress = min(1.0, _hopProgress + dt / _hopDuration);
      final eased = Curves.easeInOutCubic.transform(_hopProgress);
      final lerped = Offset.lerp(_startOffset!, _targetOffset!, eased)!;
      final hopLift = sin(_hopProgress * pi) * _hopArcHeight;
      _currentOffset = lerped;
      position.setValues(lerped.dx, lerped.dy - hopLift);
    }
  }

  @override
  void render(Canvas canvas) {
    final player = viewModel.playerById(playerId);
    if (player == null || player.isBankrupt) return;

    final isActive = viewModel.currentPlayer?.id == playerId;
    final center = Offset(size.x / 2, size.y / 2);
    final hopScale =
        _hopProgress < 1.0 ? 1.0 + 0.10 * sin(_hopProgress * pi) : 1.0;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(hopScale, hopScale);
    canvas.translate(-center.dx, -center.dy);

    if (isActive) {
      final pulse = 0.5 + 0.5 * sin(_auraTime * 4.2);
      canvas.drawCircle(
        center,
        22 + 5 * pulse,
        Paint()..color = player.color.withValues(alpha: 0.34),
      );
    }

    // Drop shadow
    final shadowDrop = _hopProgress < 1.0
        ? 4.0 + sin(_hopProgress * pi) * 6.0
        : 4.0;
    canvas.drawCircle(
      center + Offset(0, shadowDrop),
      18,
      Paint()..color = const Color(0x40000000),
    );

    // Token disc
    canvas.drawCircle(
      center,
      18,
      Paint()..color = player.color,
    );
    canvas.drawCircle(
      center,
      18,
      Paint()
        ..color = isActive ? const Color(0xFFFFF8E1) : Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = isActive ? 3.5 : 2.5,
    );

    final glyph = switch (player.token) {
      TokenKind.fortress => '♜',
      TokenKind.boat => '⛵',
      TokenKind.chest => '◈',
      TokenKind.pine => '♣',
    };

    final tp = TextPainter(
      text: TextSpan(
        text: glyph,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );

    canvas.restore();
  }
}
