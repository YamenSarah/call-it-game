import 'package:app/office/models/office_layout.dart';
import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';
import 'package:material_ui/material_ui.dart';

/// One piece of furniture or decor. Floor pieces are depth-sorted with the
/// characters by their front point, so the intern can stand behind the desk
/// or in front of it. Furniture is scenery: the player plays through the
/// UI, not by tapping the room.
class OfficePieceSprite extends SpriteComponent
    with HasGameReference<OfficeGame> {
  new(this.piece)
    : super(
        priority: switch (piece.mount) {
          Mount.leftWall || Mount.rightWall => OfficeGame.wallDecorPriority,
          Mount.flat => OfficeGame.flatPriority,
          Mount.floor => OfficeGame.depthPriority(piece.anchor.dy),
        },
        paint: Paint()..filterQuality = FilterQuality.none,
      );

  final OfficePiece piece;

  @override
  Future<void> onLoad() async {
    sprite = Sprite(game.images.fromCache(piece.assetPath));
    size = sprite!.srcSize.clone();
    final topLeft = piece.topLeft(Size(size.x, size.y));
    position.setValues(topLeft.dx, topLeft.dy);
  }
}
