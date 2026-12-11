import 'package:app/ui/share/native_share.dart';

/// No share sheet outside the browser build: always copy.
Future<ShareOutcome?> shareSheet(
  String text, {
  bool withGameLink = false,
}) async => null;
