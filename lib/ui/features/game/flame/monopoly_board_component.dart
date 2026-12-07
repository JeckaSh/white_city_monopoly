import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../../../domain/models/board_tile.dart';
import '../view_models/game_view_model.dart';
import 'board_layout_geometry.dart';

class MonopolyBoardComponent extends PositionComponent {
  MonopolyBoardComponent({required this.viewModel})
      : super(
          position: Vector2.zero(),
          size: Vector2.all(BoardLayoutGeometry.boardSize),
        );

  final GameViewModel viewModel;
  double _pulseTime = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _pulseTime += dt;
  }

  @override
  void render(Canvas canvas) {
    _drawBoardBackground(canvas);
    _drawCenterCourtyard(canvas);

    final tiles = viewModel.tiles;
    for (var i = 0; i < tiles.length; i++) {
      _drawTile(canvas, tiles[i], BoardLayoutGeometry.tiles[i]);
    }

    _drawHighlights(canvas);
  }

  void _drawBoardBackground(Canvas canvas) {
    const size = BoardLayoutGeometry.boardSize;
    final outerRect = const Rect.fromLTWH(0, 0, size, size);
    final frameRRect =
        RRect.fromRectAndRadius(outerRect, const Radius.circular(24));

    // Deep pine & gold outer frame
    final bgPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        const Offset(size, size),
        const <Color>[Color(0xFFF6F0E0), Color(0xFFE9DEC5)],
      );
    canvas.drawRRect(frameRRect, bgPaint);

    final borderPaint = Paint()
      ..color = const Color(0xFF1A362D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    canvas.drawRRect(frameRRect.deflate(4), borderPaint);
  }

  void _drawCenterCourtyard(Canvas canvas) {
    const c = BoardLayoutGeometry.cornerSize;
    const span = BoardLayoutGeometry.boardSize - c * 2;
    const innerRect = Rect.fromLTWH(c, c, span, span);

    final courtyardPaint = Paint()
      ..shader = ui.Gradient.radial(
        innerRect.center,
        span * 0.62,
        const <Color>[Color(0xFFF9F5EA), Color(0xFFE5D9BE)],
      );
    canvas.drawRect(innerRect, courtyardPaint);

    // Decorative stylized Obsha river ribbon across the courtyard
    final riverPath = Path()
      ..moveTo(innerRect.left, innerRect.bottom - 180)
      ..cubicTo(
        innerRect.left + 260,
        innerRect.bottom - 300,
        innerRect.right - 290,
        innerRect.top + 320,
        innerRect.right,
        innerRect.top + 170,
      );

    canvas.save();
    canvas.clipRect(innerRect);
    canvas.drawPath(
      riverPath,
      Paint()
        ..color = const Color(0x334FA3C7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 58
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      riverPath,
      Paint()
        ..color = const Color(0x33FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    // Inner gold frame
    canvas.drawRect(
      innerRect.deflate(14),
      Paint()
        ..color = const Color(0x55B38E36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Deck placeholders: Бельский вестник (top-left) & Купеческая казна (bottom-right)
    _drawDeckSlot(
      canvas,
      center: const Offset(c + 205, c + 195),
      angle: -0.35,
      title: 'БЕЛЬСКИЙ\nВЕСТНИК',
      subtitle: 'Городские известия',
      accent: const Color(0xFFC75B2A),
    );
    _drawDeckSlot(
      canvas,
      center: const Offset(c + span - 205, c + span - 195),
      angle: -0.35,
      title: 'КУПЕЧЕСКАЯ\nКАЗНА',
      subtitle: 'Уездный сундук',
      accent: const Color(0xFF1D6F58),
    );

    // Central crest & title of Bely (1359)
    final center = innerRect.center - const Offset(0, 62);
    _drawFortressEmblem(canvas, center - const Offset(0, 88));

    _paintText(
      canvas,
      text: 'БЕЛЫЙ',
      center: center + const Offset(0, 8),
      maxWidth: 520,
      style: const TextStyle(
        color: Color(0xFF17332A),
        fontSize: 58,
        fontWeight: FontWeight.w900,
        letterSpacing: 8,
      ),
    );
    _paintText(
      canvas,
      text: 'МОНОПОЛИЯ • ТВЕРСКАЯ ОБЛАСТЬ • 1359',
      center: center + const Offset(0, 56),
      maxWidth: 620,
      style: const TextStyle(
        color: Color(0xFF6B5A3E),
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.2,
      ),
    );

    canvas.drawRect(
      innerRect,
      Paint()
        ..color = const Color(0xFF1A362D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
  }

  void _drawFortressEmblem(Canvas canvas, Offset center) {
    final shieldRect = Rect.fromCenter(center: center, width: 112, height: 112);
    final rrect =
        RRect.fromRectAndRadius(shieldRect, const Radius.circular(26));
    canvas.drawRRect(
      rrect,
      Paint()..color = const Color(0xFF1A362D),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = const Color(0xFFD4AF37)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );

    // Green rampart mound
    final moundRect =
        Rect.fromCenter(center: center + const Offset(0, 34), width: 78, height: 34);
    canvas.drawArc(
      moundRect,
      pi,
      pi,
      true,
      Paint()..color = const Color(0xFF3E8E5B),
    );

    // White fortress tower
    final towerRect =
        Rect.fromCenter(center: center + const Offset(0, 2), width: 38, height: 46);
    final ivory = Paint()..color = const Color(0xFFFDFBF5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(towerRect, const Radius.circular(3)),
      ivory,
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(towerRect.left + i * 14, towerRect.top - 9, 10, 10),
        ivory,
      );
    }
    // Golden gate
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromCenter(
          center: Offset(center.dx, towerRect.bottom - 10),
          width: 14,
          height: 20,
        ),
        topLeft: const Radius.circular(7),
        topRight: const Radius.circular(7),
      ),
      Paint()..color = const Color(0xFFD4AF37),
    );
  }

  void _drawDeckSlot(
    Canvas canvas, {
    required Offset center,
    required double angle,
    required String title,
    required String subtitle,
    required Color accent,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    const cardRect = Rect.fromLTWH(-110, -68, 220, 136);
    final rrect = RRect.fromRectAndRadius(cardRect, const Radius.circular(16));
    canvas.drawRRect(
      rrect.shift(const Offset(4, 6)),
      Paint()..color = const Color(0x22000000),
    );
    canvas.drawRRect(
      rrect,
      Paint()..color = const Color(0xFFFAF6EB),
    );
    canvas.drawRRect(
      rrect.deflate(6),
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    _paintText(
      canvas,
      text: title,
      center: const Offset(0, -10),
      maxWidth: 190,
      style: TextStyle(
        color: accent,
        fontSize: 20,
        fontWeight: FontWeight.w900,
        height: 1.15,
        letterSpacing: 1.2,
      ),
    );
    _paintText(
      canvas,
      text: subtitle,
      center: const Offset(0, 38),
      maxWidth: 190,
      style: const TextStyle(
        color: Color(0xFF5D5342),
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );

    canvas.restore();
  }

  void _drawTile(Canvas canvas, BoardTile tile, TileGeometry geom) {
    final r = geom.rect;
    final prop = viewModel.propertyStateOf(tile.index);
    final owner = viewModel.playerById(prop.ownerId);

    // Base tile fill
    final baseColor = geom.side == TileSide.corner
        ? const Color(0xFFEFE6CF)
        : const Color(0xFFFAF6EC);
    canvas.drawRect(r, Paint()..color = baseColor);

    // Subtle owner tint & outer edge marker
    if (owner != null) {
      canvas.drawRect(
        r,
        Paint()..color = owner.color.withValues(alpha: 0.11),
      );
      final ownerRibbon = _outerRibbonRect(r, geom.side);
      canvas.drawRect(ownerRibbon, Paint()..color = owner.color);
    }

    if (geom.side == TileSide.corner) {
      _drawCornerContent(canvas, tile, r);
    } else {
      _drawEdgeTileContent(canvas, tile, geom, prop);
    }

    // Mortgage stamp
    if (prop.isMortgaged) {
      _drawMortgagedBadge(canvas, r);
    }

    // Tile border
    canvas.drawRect(
      r,
      Paint()
        ..color = const Color(0xFF28463B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  Rect _outerRibbonRect(Rect r, TileSide side) {
    const t = 8.0;
    switch (side) {
      case TileSide.bottom:
        return Rect.fromLTWH(r.left, r.bottom - t, r.width, t);
      case TileSide.top:
        return Rect.fromLTWH(r.left, r.top, r.width, t);
      case TileSide.left:
        return Rect.fromLTWH(r.left, r.top, t, r.height);
      case TileSide.right:
        return Rect.fromLTWH(r.right - t, r.top, t, r.height);
      case TileSide.corner:
        return Rect.zero;
    }
  }

  void _drawCornerContent(Canvas canvas, BoardTile tile, Rect r) {
    switch (tile.type) {
      case TileType.start:
        canvas.drawCircle(
          r.center - const Offset(0, 18),
          40,
          Paint()..color = const Color(0x222E7D32),
        );
        _paintText(
          canvas,
          text: 'СТАРТ',
          center: r.center - const Offset(0, 26),
          maxWidth: r.width - 20,
          style: const TextStyle(
            color: Color(0xFF1B5E20),
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        );
        _paintText(
          canvas,
          text: 'Въезд в Белый\n+200 ₽',
          center: r.center + const Offset(0, 26),
          maxWidth: r.width - 18,
          style: const TextStyle(
            color: Color(0xFF1F382F),
            fontSize: 16,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        );

      case TileType.jail:
        final cellRect = Rect.fromLTWH(r.right - 122, r.top + 4, 118, 118);
        canvas.drawRRect(
          RRect.fromRectAndRadius(cellRect, const Radius.circular(10)),
          Paint()..color = const Color(0xFFE3C8A8),
        );
        final barPaint = Paint()
          ..color = const Color(0xFF3E3B39)
          ..strokeWidth = 3;
        for (var i = 1; i <= 4; i++) {
          final x = cellRect.left + i * (cellRect.width / 5);
          canvas.drawLine(
            Offset(x, cellRect.top + 10),
            Offset(x, cellRect.bottom - 30),
            barPaint,
          );
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(cellRect, const Radius.circular(10)),
          Paint()
            ..color = const Color(0xFF3E3B39)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
        _paintText(
          canvas,
          text: 'ОСТРОГ',
          center: Offset(cellRect.center.dx, cellRect.bottom - 15),
          maxWidth: 110,
          style: const TextStyle(
            color: Color(0xFF2B221E),
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        );
        _paintText(
          canvas,
          text: 'Просто\nпрогулка',
          center: Offset(r.left + 64, r.bottom - 28),
          maxWidth: 120,
          style: const TextStyle(
            color: Color(0xFF37474F),
            fontSize: 14,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        );

      case TileType.freeParking:
        canvas.drawCircle(
          r.center - const Offset(0, 18),
          38,
          Paint()..color = const Color(0x252E7D32),
        );
        _paintText(
          canvas,
          text: 'СКВЕР\nНА ВАЛУ',
          center: r.center - const Offset(0, 14),
          maxWidth: r.width - 20,
          style: const TextStyle(
            color: Color(0xFF1B5E20),
            fontSize: 21,
            fontWeight: FontWeight.w900,
            height: 1.1,
          ),
        );
        _paintText(
          canvas,
          text: 'Отдых у Обши',
          center: r.center + const Offset(0, 44),
          maxWidth: r.width - 20,
          style: const TextStyle(
            color: Color(0xFF4E5D52),
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        );

      case TileType.goToJail:
        canvas.drawCircle(
          r.center - const Offset(0, 18),
          38,
          Paint()..color = const Color(0x24C62828),
        );
        _paintText(
          canvas,
          text: 'КАРАУЛ!',
          center: r.center - const Offset(0, 22),
          maxWidth: r.width - 20,
          style: const TextStyle(
            color: Color(0xFFB71C1C),
            fontSize: 23,
            fontWeight: FontWeight.w900,
          ),
        );
        _paintText(
          canvas,
          text: 'На Гауптвахту',
          center: r.center + const Offset(0, 28),
          maxWidth: r.width - 16,
          style: const TextStyle(
            color: Color(0xFF3E2723),
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        );

      default:
        break;
    }
  }

  void _drawEdgeTileContent(
    Canvas canvas,
    BoardTile tile,
    TileGeometry geom,
    PropertyState prop,
  ) {
    final r = geom.rect;
    const h = BoardLayoutGeometry.headerThickness;

    Rect? headerRect;
    Rect contentRect = r;

    if (tile.group != null) {
      switch (geom.side) {
        case TileSide.bottom:
          headerRect = Rect.fromLTWH(r.left, r.top, r.width, h);
          contentRect = Rect.fromLTWH(r.left + 4, r.top + h + 4, r.width - 8, r.height - h - 14);
        case TileSide.top:
          headerRect = Rect.fromLTWH(r.left, r.bottom - h, r.width, h);
          contentRect = Rect.fromLTWH(r.left + 4, r.top + 10, r.width - 8, r.height - h - 14);
        case TileSide.left:
          headerRect = Rect.fromLTWH(r.right - h, r.top, h, r.height);
          contentRect = Rect.fromLTWH(r.left + 10, r.top + 4, r.width - h - 14, r.height - 8);
        case TileSide.right:
          headerRect = Rect.fromLTWH(r.left, r.top, h, r.height);
          contentRect = Rect.fromLTWH(r.left + h + 4, r.top + 4, r.width - h - 14, r.height - 8);
        case TileSide.corner:
          break;
      }

      if (headerRect != null) {
        canvas.drawRect(headerRect, Paint()..color = tile.group!.color);
        canvas.drawRect(
          headerRect,
          Paint()
            ..color = const Color(0xFF28463B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        _drawBuildings(canvas, headerRect, geom.side, prop.level);
      }
    } else {
      contentRect = r.deflate(8);
    }

    // Symbol / glyph badge for special non-street tiles
    String? badge;
    Color badgeColor = const Color(0xFF1E3A31);
    switch (tile.type) {
      case TileType.transport:
        badge = 'ТРАКТ';
        badgeColor = const Color(0xFF263238);
      case TileType.utility:
        badge = 'РЕСУРС';
        badgeColor = const Color(0xFF00695C);
      case TileType.chance:
        badge = '?';
        badgeColor = const Color(0xFFC75B2A);
      case TileType.chest:
        badge = '✦';
        badgeColor = const Color(0xFF1D6F58);
      case TileType.tax:
        badge = 'СБОР';
        badgeColor = const Color(0xFF8D1F1F);
      default:
        break;
    }

    final isVerticalCard =
        geom.side == TileSide.bottom || geom.side == TileSide.top;

    if (badge != null) {
      final badgeY = isVerticalCard
          ? contentRect.top + 18
          : contentRect.top + 15;
      _paintText(
        canvas,
        text: badge,
        center: Offset(contentRect.center.dx, badgeY),
        maxWidth: contentRect.width,
        style: TextStyle(
          color: badgeColor,
          fontSize: badge.length == 1 ? 24 : 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      );
    }

    final titleCenterY = isVerticalCard
        ? contentRect.center.dy - (tile.price > 0 || tile.taxAmount > 0 ? 10 : 0)
        : contentRect.center.dy - (tile.price > 0 || tile.taxAmount > 0 ? 8 : -4);

    _paintText(
      canvas,
      text: tile.shortName,
      center: Offset(contentRect.center.dx, titleCenterY),
      maxWidth: contentRect.width - 2,
      maxLines: 3,
      style: const TextStyle(
        color: Color(0xFF172822),
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
        height: 1.12,
      ),
    );

    final priceLabel = tile.isPurchasable
        ? '${tile.price} ₽'
        : (tile.taxAmount > 0 ? '-${tile.taxAmount} ₽' : null);

    if (priceLabel != null) {
      _paintText(
        canvas,
        text: priceLabel,
        center: Offset(contentRect.center.dx, contentRect.bottom - 12),
        maxWidth: contentRect.width,
        style: TextStyle(
          color: tile.taxAmount > 0
              ? const Color(0xFFB71C1C)
              : const Color(0xFF3E4E46),
          fontSize: 13,
          fontWeight: FontWeight.w900,
        ),
      );
    }
  }

  void _drawBuildings(
    Canvas canvas,
    Rect headerRect,
    TileSide side,
    int level,
  ) {
    if (level <= 0) return;
    final horizontal = side == TileSide.bottom || side == TileSide.top;

    if (level >= 5) {
      // Hotel (Гостиный двор) — golden starred emblem
      final hotelRect = Rect.fromCenter(
        center: headerRect.center,
        width: horizontal ? 34 : 20,
        height: horizontal ? 18 : 34,
      );
      final rrect =
          RRect.fromRectAndRadius(hotelRect, const Radius.circular(4));
      canvas.drawRRect(rrect, Paint()..color = const Color(0xFFFFD54F));
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = const Color(0xFF3E2723)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      _paintText(
        canvas,
        text: '★',
        center: headerRect.center,
        maxWidth: 24,
        style: const TextStyle(
          color: Color(0xFF4E342E),
          fontSize: 13,
          fontWeight: FontWeight.w900,
        ),
      );
      return;
    }

    // 1..4 houses (Усадьбы)
    const boxSize = 14.0;
    const gap = 4.0;
    final totalSpan = level * boxSize + (level - 1) * gap;
    for (var i = 0; i < level; i++) {
      final offset = -totalSpan / 2 + boxSize / 2 + i * (boxSize + gap);
      final center = horizontal
          ? Offset(headerRect.center.dx + offset, headerRect.center.dy)
          : Offset(headerRect.center.dx, headerRect.center.dy + offset);
      final houseRect =
          Rect.fromCenter(center: center, width: boxSize, height: boxSize);
      final rrect =
          RRect.fromRectAndRadius(houseRect, const Radius.circular(3));
      canvas.drawRRect(rrect, Paint()..color = const Color(0xFFFDFBF7));
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = const Color(0xFF1B5E20)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  void _drawMortgagedBadge(Canvas canvas, Rect r) {
    canvas.drawRect(
      r,
      Paint()..color = const Color(0x5537474F),
    );
    final pill = Rect.fromCenter(center: r.center, width: 76, height: 22);
    final rrect = RRect.fromRectAndRadius(pill, const Radius.circular(6));
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFFD32F2F));
    _paintText(
      canvas,
      text: 'ЗАЛОГ',
      center: r.center,
      maxWidth: 72,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w900,
        letterSpacing: 1,
      ),
    );
  }

  void _drawHighlights(Canvas canvas) {
    final pulse = 0.55 + 0.45 * sin(_pulseTime * 4.5);

    final activePos = viewModel.currentPlayer?.position;
    if (activePos != null) {
      final r = BoardLayoutGeometry.tiles[activePos].rect;
      canvas.drawRect(
        r.deflate(2),
        Paint()
          ..color = (viewModel.currentPlayer?.color ?? Colors.amber)
              .withValues(alpha: 0.45 + 0.35 * pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
    }

    final selected = viewModel.selectedTileIndex;
    if (selected != null) {
      final r = BoardLayoutGeometry.tiles[selected].rect;
      canvas.drawRect(
        r.deflate(3),
        Paint()
          ..color = const Color(0xFFD4AF37).withValues(alpha: 0.7 + 0.3 * pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.5,
      );
    }
  }

  void _paintText(
    Canvas canvas, {
    required String text,
    required Offset center,
    required double maxWidth,
    required TextStyle style,
    int maxLines = 2,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);

    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }
}
