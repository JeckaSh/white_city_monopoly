import 'dart:ui';

enum TileSide { corner, bottom, left, top, right }

class TileGeometry {
  const TileGeometry({
    required this.index,
    required this.rect,
    required this.side,
  });

  final int index;
  final Rect rect;
  final TileSide side;

  Offset get center => rect.center;
}

class BoardLayoutGeometry {
  static const double boardSize = 1260.0;
  static const double cornerSize = 180.0;
  static const double edgeTileSpan = 100.0;
  static const double headerThickness = 28.0;

  static final List<TileGeometry> tiles = List<TileGeometry>.generate(
    40,
    _computeTile,
    growable: false,
  );

  static TileGeometry _computeTile(int index) {
    if (index == 0) {
      return const TileGeometry(
        index: 0,
        rect: Rect.fromLTWH(1080, 1080, cornerSize, cornerSize),
        side: TileSide.corner,
      );
    }
    if (index < 10) {
      final x = 1080.0 - index * edgeTileSpan;
      return TileGeometry(
        index: index,
        rect: Rect.fromLTWH(x, 1080, edgeTileSpan, cornerSize),
        side: TileSide.bottom,
      );
    }
    if (index == 10) {
      return const TileGeometry(
        index: 10,
        rect: Rect.fromLTWH(0, 1080, cornerSize, cornerSize),
        side: TileSide.corner,
      );
    }
    if (index < 20) {
      final k = index - 10;
      final y = 1080.0 - k * edgeTileSpan;
      return TileGeometry(
        index: index,
        rect: Rect.fromLTWH(0, y, cornerSize, edgeTileSpan),
        side: TileSide.left,
      );
    }
    if (index == 20) {
      return const TileGeometry(
        index: 20,
        rect: Rect.fromLTWH(0, 0, cornerSize, cornerSize),
        side: TileSide.corner,
      );
    }
    if (index < 30) {
      final k = index - 20;
      final x = cornerSize + (k - 1) * edgeTileSpan;
      return TileGeometry(
        index: index,
        rect: Rect.fromLTWH(x, 0, edgeTileSpan, cornerSize),
        side: TileSide.top,
      );
    }
    if (index == 30) {
      return const TileGeometry(
        index: 30,
        rect: Rect.fromLTWH(1080, 0, cornerSize, cornerSize),
        side: TileSide.corner,
      );
    }
    final k = index - 30;
    final y = cornerSize + (k - 1) * edgeTileSpan;
    return TileGeometry(
      index: index,
      rect: Rect.fromLTWH(1080, y, cornerSize, edgeTileSpan),
      side: TileSide.right,
    );
  }

  static int? hitTestTile(Offset boardPoint) {
    for (final geom in tiles) {
      if (geom.rect.contains(boardPoint)) {
        return geom.index;
      }
    }
    return null;
  }

  static Offset tokenAnchor({
    required int tileIndex,
    required bool inJail,
    required int slotIndex,
    required int slotCount,
  }) {
    final geom = tiles[tileIndex];
    final r = geom.rect;

    if (tileIndex == 10) {
      if (inJail) {
        final cellCenter = Offset(r.right - 62, r.top + 62);
        if (slotCount <= 1) return cellCenter;
        if (slotCount <= 4) {
          final dx = (slotIndex % 2 == 0 ? -16.0 : 16.0);
          final dy = slotCount > 2 ? (slotIndex >= 2 ? 16.0 : -12.0) : 0.0;
          return cellCenter + Offset(dx, dy);
        }
        const jail6Offsets = <Offset>[
          Offset(-24, -14),
          Offset(0, -14),
          Offset(24, -14),
          Offset(-24, 15),
          Offset(0, 15),
          Offset(24, 15),
        ];
        return cellCenter + jail6Offsets[slotIndex % jail6Offsets.length];
      } else {
        // Just visiting along outer L-corridor (supports up to 6 visitors)
        const visitOffsets = <Offset>[
          Offset(30, 36),
          Offset(30, 82),
          Offset(30, 128),
          Offset(68, 148),
          Offset(110, 148),
          Offset(150, 148),
        ];
        return r.topLeft + visitOffsets[slotIndex % visitOffsets.length];
      }
    }

    var base = r.center;
    switch (geom.side) {
      case TileSide.bottom:
        base = Offset(r.center.dx, r.bottom - 52);
      case TileSide.top:
        base = Offset(r.center.dx, r.top + 52);
      case TileSide.left:
        base = Offset(r.left + 54, r.center.dy);
      case TileSide.right:
        base = Offset(r.right - 54, r.center.dy);
      case TileSide.corner:
        base = r.center;
    }

    if (slotCount <= 1) return base;
    if (slotCount <= 4) {
      const offsets4 = <Offset>[
        Offset(-18, -16),
        Offset(18, -16),
        Offset(-18, 18),
        Offset(18, 18),
      ];
      return base + offsets4[slotIndex % offsets4.length];
    }

    // 5..6 co-located tokens: arrange 3x2 along wider tile axis
    if (geom.side == TileSide.left || geom.side == TileSide.right) {
      const vertical6Offsets = <Offset>[
        Offset(-16, -26),
        Offset(16, -26),
        Offset(-16, 0),
        Offset(16, 0),
        Offset(-16, 26),
        Offset(16, 26),
      ];
      return base + vertical6Offsets[slotIndex % vertical6Offsets.length];
    }

    const horizontal6Offsets = <Offset>[
      Offset(-26, -15),
      Offset(0, -15),
      Offset(26, -15),
      Offset(-26, 16),
      Offset(0, 16),
      Offset(26, 16),
    ];
    return base + horizontal6Offsets[slotIndex % horizontal6Offsets.length];
  }
}
