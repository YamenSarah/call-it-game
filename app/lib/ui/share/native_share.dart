import 'package:app/ui/share/native_share_io.dart'
    if (dart.library.js_interop) 'package:app/ui/share/native_share_web.dart'
    as platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// How a share went.
enum ShareOutcome {
  /// The phone's share sheet opened and the player picked an app.
  shared,

  /// The share sheet opened and the player closed it.
  dismissed,

  /// No share sheet here (desktop, tests): the text went to the clipboard.
  copied,

  /// Neither worked (the browser refused the clipboard too).
  failed,
}

/// Opens the device's own share sheet (Messages, WhatsApp, mail...) through
/// the Web Share API on phones and tablets, and copies to the clipboard
/// everywhere else. Desktop browsers that have a share sheet still copy:
/// pasting into a chat is what people do there.
abstract final class NativeShare {
  /// Tests replace the share sheet. Return null for "no share sheet here".
  @visibleForTesting
  static Future<ShareOutcome?> Function(String text, {bool withGameLink})?
  override;

  /// Shares [text]. With [withGameLink] the share sheet also carries the
  /// game's address (most apps add it under the text) so friends can tap
  /// through; the clipboard gets [text] alone.
  static Future<ShareOutcome> share(
    String text, {
    bool withGameLink = false,
  }) async {
    final sheet = override ?? platform.shareSheet;
    final outcome = await sheet(text, withGameLink: withGameLink);
    if (outcome != null) return outcome;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      return ShareOutcome.copied;
    } on Object {
      // After a refused share sheet the tap no longer counts as a user
      // gesture, and some browsers then refuse the clipboard as well.
      return ShareOutcome.failed;
    }
  }
}
