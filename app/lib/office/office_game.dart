import 'package:app/office/components/intern.dart';
import 'package:app/office/components/office_room.dart';
import 'package:app/office/components/prop_hotspot.dart';
import 'package:app/office/components/prop_marker.dart';
import 'package:app/office/models/office_prop.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

/// The Intern office: the home screen. Tapping a prop walks the intern
/// over and then calls [onPropOpened]; the Flutter page decides what that
/// prop does (open the case, show "coming soon"). No game rules live here.
class OfficeGame extends FlameGame {
  new({required this.onPropOpened})
    : super(
        camera: CameraComponent.withFixedResolution(
          width: logicalWidth,
          height: logicalHeight,
        ),
      );

  /// The office canvas in art pixels (docs/art.md).
  static const double logicalWidth = 384;
  static const double logicalHeight = 416;

  /// Where the intern waits, in the open middle of the floor.
  static final Vector2 homePoint = Vector2(240, 300);

  final ValueChanged<OfficeProp> onPropOpened;

  late final Intern intern;

  /// Transparent, so the page background shows around the room.
  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    await images.loadAll([OfficeRoom.assetPath, Intern.assetPath]);
    camera.viewfinder.anchor = Anchor.topLeft;
    intern = Intern(position: homePoint.clone());
    await world.addAll([
      OfficeRoom(),
      for (final prop in OfficeProp.values) PropHotspot(prop),
      intern,
      // Over the stack of case folders on the filing cabinet.
      PropMarker(position: Vector2(158, 136)),
    ]);
  }

  /// Called by a hotspot: walk over, then open.
  void propTapped(OfficeProp prop) {
    final stand = prop.standPoint;
    intern.walkTo(Vector2(stand.dx, stand.dy), () => onPropOpened(prop));
  }
}
