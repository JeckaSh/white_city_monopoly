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
        final dx = (slotIndex % 2 == 0 ? -16.0 : 16.0) * (slotCount > 1 ? 1 : 0);
        final dy = (slotIndex >= 2 ? 16.0 : -12.0) * (slotCount > 2 ? 1 : 0);
        return cellCenter + Offset(dx, dy);
      } else {
        // Just visiting along outer L-corridor
        const visitOffsets = <Offset>[
          Offset(34, 48),
          Offset(34, 108),
          Offset(76, 146),
          Offset(132, 146),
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
    const offsets = <Offset>[
      Offset(-18, -16),
      Offset(18, -16),
      Offset(-18, 18),
      Offset(18, 18),
    ];
    return base + offsets[slotIndex % offsets.length];
  }
}
