import 'package:app/office/models/office_layout.dart';
import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:material_ui/material_ui.dart';

/// One piece of furniture or decor. Floor pieces are depth-sorted with the
/// intern by their front point, so the intern can stand behind the desk or
/// in front of it. Tappable pieces only report the tap to the game; what it
/// does is decided outside Flame.
class OfficePieceSprite extends SpriteComponent
    with TapCallbacks, HoverCallbacks, HasGameReference<OfficeGame> {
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

  @override
  bool containsLocalPoint(Vector2 point) =>
      piece.prop != null && super.containsLocalPoint(point);

  @override
  void onTapUp(TapUpEvent event) {
    final prop = piece.prop;
    if (prop != null) game.propTapped(prop);
  }

  @override
  void onHoverEnter() {
    if (piece.prop != null) game.mouseCursor = SystemMouseCursors.click;
  }

  @override
  void onHoverExit() => game.mouseCursor = MouseCursor.defer;
}
