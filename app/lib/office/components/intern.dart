import 'dart:ui';

import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';

/// The player's intern. Walks to a prop before it opens; that walk is the
/// only motion state in the office and it never affects the game.
class Intern extends SpriteComponent with HasGameReference<OfficeGame> {
  new({super.position})
    : super(
        size: Vector2(48, 96),
        // The feet: the sprite stands at x 24, y 84 of its 48x96 canvas.
        anchor: const Anchor(0.5, 0.875),
        paint: Paint()..filterQuality = FilterQuality.none,
        priority: OfficeGame.depthPriority(position?.y ?? 0),
      );

  static const String assetPath = 'office/intern.png';

  /// Art pixels per second.
  static const double speed = 140;

  final Vector2 _target = Vector2.zero();
  final Vector2 _step = Vector2.zero();
  VoidCallback? _onArrive;
  double _clock = 0;

  bool get isWalking => _onArrive != null;

  @override
  Future<void> onLoad() async {
    sprite = Sprite(game.images.fromCache(assetPath));
  }

  /// Walks to [target] and calls [onArrive] there. A new walk replaces the
  /// old one and its callback.
  void walkTo(Vector2 target, VoidCallback onArrive) {
    _target.setFrom(target);
    _onArrive = onArrive;
    // The sprite faces down-left; mirror it when walking right.
    if ((target.x - position.x).abs() > 1 &&
        (target.x > position.x) != isFlippedHorizontally) {
      flipHorizontallyAroundCenter();
    }
  }

  @override
  void update(double dt) {
    final onArrive = _onArrive;
    if (onArrive == null) return;
    _clock += dt;
    _step
      ..setFrom(_target)
      ..sub(position);
    final distance = _step.length;
    final travel = speed * dt;
    if (distance <= travel) {
      position.setFrom(_target);
      _sortByDepth();
      _onArrive = null;
      onArrive();
      return;
    }
    _step.scale(travel / distance);
    position.add(_step);
    _sortByDepth();
  }

  /// Keeps the intern behind what is in front of them and in front of what
  /// is behind, as they walk.
  void _sortByDepth() {
    final depth = OfficeGame.depthPriority(position.y);
    if (depth != priority) priority = depth;
  }

  /// A one-pixel hop every other step while walking, so it reads as a walk.
  double get hop => isWalking && (_clock * 8).floor().isOdd ? 1 : 0;

  @override
  void render(Canvas canvas) {
    final y = hop;
    if (y == 0) return super.render(canvas);
    canvas
      ..save()
      ..translate(0, -y);
    super.render(canvas);
    canvas.restore();
  }
}
