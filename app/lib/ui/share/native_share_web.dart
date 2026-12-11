import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:app/ui/share/native_share.dart';

extension type _ShareData._(JSObject _) implements JSObject {
  external factory({String text, String url});
}

extension type _Navigator._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> share(_ShareData data);
  external bool canShare(_ShareData data);
}

extension type _MediaQueryList._(JSObject _) implements JSObject {
  external bool get matches;
}

@JS('navigator')
external _Navigator get _navigator;

@JS('location.origin')
external String get _origin;

@JS('matchMedia')
external _MediaQueryList _matchMedia(String query);

/// The Web Share API, on touch devices only. Null when there is no sheet
/// or the browser refused it, so the caller copies instead.
///
/// Must run straight from the tap (no await before it): browsers only
/// open the sheet during a user gesture.
Future<ShareOutcome?> shareSheet(
  String text, {
  bool withGameLink = false,
}) async {
  if (!_navigator.has('share') || !_matchMedia('(pointer: coarse)').matches) {
    return null;
  }
  final data = withGameLink
      ? _ShareData(text: text, url: '$_origin/')
      : _ShareData(text: text);
  if (_navigator.has('canShare') && !_navigator.canShare(data)) return null;
  try {
    await _navigator.share(data).toDart;
    return ShareOutcome.shared;
  } on Object catch (error) {
    // AbortError: the player closed the sheet. Anything else (no gesture,
    // permissions policy) falls back to the clipboard.
    return _isAbort(error) ? ShareOutcome.dismissed : null;
  }
}

/// Whether [error] is the DOMException for a closed share sheet. Reads its
/// `name`, and falls back to the text for compilers that wrap JS errors.
bool _isAbort(Object error) {
  try {
    final name = (error as JSObject).getProperty<JSAny?>('name'.toJS);
    if (name.isA<JSString>() && (name! as JSString).toDart == 'AbortError') {
      return true;
    }
  } on Object {
    // Not a JS object here.
  }
  return '$error'.contains('AbortError');
}
