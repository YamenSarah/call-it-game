// Picks how a bundled sound is handed to `package:audioplayers`.
export 'sound_source_io.dart'
    if (dart.library.js_interop) 'sound_source_web.dart';
