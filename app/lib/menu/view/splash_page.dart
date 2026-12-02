import 'dart:async';

import 'package:app/menu/view/title_page.dart';
import 'package:app/ui/fade_route.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/game_logo.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:material_ui/material_ui.dart';

/// The first screen: the logo on the night background while the title art
/// and icons load, then on to the title menu. A tap skips the wait.
class SplashPage extends StatefulWidget {
  const new({this.showScene = true, super.key});

  /// Passed on to the pages after this one; tests turn the Flame scenes off.
  final bool showScene;

  /// How long the logo stays up.
  static const Duration hold = Duration(milliseconds: 1600);

  /// Icons the first screens show, warmed up so they don't pop in.
  static const List<String> warmIcons = [
    ...['book', 'gear', 'trophy', 'stats', 'chart', 'flame', 'heart_full'],
    ...['token', 'clock'],
  ];

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _timer;
  bool _left = false;
  bool _warmed = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(SplashPage.hold, _leave);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_warmed) return;
    _warmed = true;
    for (final image in [
      const AssetImage(TitlePage.artAsset),
      for (final icon in SplashPage.warmIcons)
        AssetImage(PixelIcon.assetFor(icon)),
    ]) {
      unawaited(precacheImage(image, context, onError: (_, _) {}));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    _timer?.cancel();
    Navigator.of(context).pushReplacement(
      fadeRoute<void>((_) => TitlePage(showScene: widget.showScene)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: GestureDetector(
      key: const Key('splash'),
      behavior: HitTestBehavior.opaque,
      onTap: _leave,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameLogo(animate: !MediaQuery.disableAnimationsOf(context)),
              const SizedBox(height: Space.l),
              Text(
                'One patient a day. Make the call.',
                style: GameText.label.onNightSoft,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
