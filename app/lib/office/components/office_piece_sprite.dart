import 'package:app/office/models/iso_depth.dart';
import 'package:app/office/models/office_map.dart';
import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';
import 'package:material_ui/material_ui.dart';

/// Something the office sorts by depth: standing furniture and characters.
abstract interface class DepthSorted {
  /// The floor it stands on right now.
  IsoBox get depthBox;
}

/// One piece of furniture or decor from the map. Standing pieces are
/// depth-sorted with the characters by their footprint, so the intern can
/// walk behind the desk or in front of it. Furniture is scenery: the
/// player plays through the UI, not by tapping the room.
class OfficePieceSprite extends SpriteComponent
    with HasGameReference<OfficeGame>
    implements DepthSorted {
  new(this.piece)
    : super(
        priority: switch (piece.kind) {
          PieceKind.wall => OfficeGame.wallDecorPriority,
          PieceKind.flat => OfficeGame.flatPriority,
          // Set by OfficeGame.sortDepth.
          PieceKind.standing => 0,
        },
        anchor: Anchor.bottomCenter,
        paint: Paint()..filterQuality = FilterQuality.none,
      );

  final MapPiece piece;

  @override
  IsoBox get depthBox => piece.box!;

  @override
  void onLoad() {
    sprite = Sprite(game.images.fromCache(piece.image));
    size = sprite!.srcSize.clone();
    if (piece.flipped) flipHorizontallyAroundCenter();
    // Whole pixels: an odd-width image centred on a point would blur.
    position.setValues(
      (piece.bottomCenter.dx - size.x / 2).roundToDouble() + size.x / 2,
      piece.bottomCenter.dy.roundToDouble(),
    );
  }
}
