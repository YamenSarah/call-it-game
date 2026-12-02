import 'package:app/office/components/intern.dart';
import 'package:app/office/components/office_floor.dart';
import 'package:app/office/components/office_piece_sprite.dart';
import 'package:app/office/components/office_walls.dart';
import 'package:app/office/components/prop_marker.dart';
import 'package:app/office/models/office_grid.dart';
import 'package:app/office/models/office_layout.dart';
import 'package:app/office/models/office_prop.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

/// The Intern office: the home screen. An isometric tile floor, two walls,
/// and separate furniture sprites depth-sorted with the intern. Tapping a
/// prop walks the intern over and then calls [onPropOpened]; the Flutter
/// page decides what that prop does. No game rules live here.
class OfficeGame extends FlameGame {
  new({required this.onPropOpened})
    : super(
        camera: CameraComponent.withFixedResolution(
          width: logicalWidth,
          height: logicalHeight,
        ),
      );

  static const double logicalWidth = OfficeGrid.width;
  static const double logicalHeight = OfficeGrid.height;

  // Draw order: walls, floor, wall decor, rugs, then everything standing on
  // the floor by how far forward it is.
  static const int wallPriority = -4000;
  static const int floorPriority = -3000;
  static const int wallDecorPriority = -2000;
  static const int flatPriority = -1000;

  /// Priority for something standing with its front at screen `y`: further
  /// forward draws later.
  static int depthPriority(double y) => (y * 4).round();

  /// Where the intern waits: the middle of the rug.
  static const int homeCol = 4;
  static const int homeRow = 4;

  final ValueChanged<OfficeProp> onPropOpened;

  late final Intern intern;

  /// Transparent, so the page background shows around the room.
  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    await images.loadAll([
      OfficeWalls.assetPath,
      ...OfficeFloor.tilePaths,
      Intern.assetPath,
      for (final piece in OfficeLayout.pieces) piece.assetPath,
    ]);
    camera.viewfinder.anchor = Anchor.topLeft;
    final home = OfficeGrid.tileCenter(homeCol, homeRow);
    intern = Intern(position: Vector2(home.dx, home.dy));
    final pieces = [
      for (final piece in OfficeLayout.pieces) OfficePieceSprite(piece),
    ];
    await world.addAll([OfficeWalls(), OfficeFloor(), ...pieces, intern]);
    // Over the case folders on the filing cabinet.
    final cabinet = pieces.firstWhere(
      (p) => p.piece.prop == OfficeProp.caseFile,
    );
    await world.add(
      PropMarker(position: Vector2(cabinet.center.x, cabinet.position.y - 3)),
    );
  }

  /// Called by a tappable piece: walk over, then open.
  void propTapped(OfficeProp prop) {
    final stand = OfficeGrid.tileCenter(prop.standCol, prop.standRow);
    intern.walkTo(Vector2(stand.dx, stand.dy), () => onPropOpened(prop));
  }
}
