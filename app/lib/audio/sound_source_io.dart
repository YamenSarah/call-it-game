import 'package:audioplayers/audioplayers.dart';

/// The audioplayers source for [asset], a path under `assets/` such as
/// `audio/tap.mp3`. Off the web the asset bundle serves it as is.
Source soundSource(String asset) => AssetSource(asset);
