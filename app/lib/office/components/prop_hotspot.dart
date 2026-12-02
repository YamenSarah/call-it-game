import 'package:app/office/models/office_prop.dart';
import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:material_ui/material_ui.dart';

/// An invisible tap area over one prop in the office art. It only reports
/// the tap to the game; what the tap does is decided outside Flame.
class PropHotspot extends PositionComponent
    with TapCallbacks, HoverCallbacks, HasGameReference<OfficeGame> {
  new(this.prop)
    : super(
        position: Vector2(prop.hitBox.left, prop.hitBox.top),
        size: Vector2(prop.hitBox.width, prop.hitBox.height),
      );

  final OfficeProp prop;

  @override
  void onTapUp(TapUpEvent event) => game.propTapped(prop);

  @override
  void onHoverEnter() => game.mouseCursor = SystemMouseCursors.click;

  @override
  void onHoverExit() => game.mouseCursor = MouseCursor.defer;
}
