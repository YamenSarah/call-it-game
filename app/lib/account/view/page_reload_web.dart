import 'dart:js_interop';

@JS('window.location.reload')
external void _reload();

/// Reloads the page, so the game starts again from the splash screen.
void reloadPage() => _reload();
