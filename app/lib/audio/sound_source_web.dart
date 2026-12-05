import 'dart:ui_web' as ui_web;

import 'package:audioplayers/audioplayers.dart';

/// The audioplayers source for [asset], a path under `assets/` such as
/// `audio/tap.mp3`.
///
/// On the web audioplayers fetches `assets/assets/<asset>` itself, but the
/// release build (`--web-content-hash`) renames every asset to
/// `tap.<hash>.mp3`, so that URL does not exist and every sound was silent.
/// The engine's asset manager knows the hashed name, so ask it for the URL.
Source soundSource(String asset) =>
    UrlSource(ui_web.assetManager.getAssetUrl('assets/$asset'));
