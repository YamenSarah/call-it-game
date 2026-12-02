import 'package:app/app/app.dart';
import 'package:app/daily_case/data/case_repository.dart';
import 'package:material_ui/material_ui.dart';

/// The API base URL. On the web build it defaults to the page's own origin,
/// because the server serves the app. Override with
/// `--dart-define=API_BASE_URL=http://localhost:8080` for local dev.
const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

void main() {
  final baseUri = _apiBaseUrl.isEmpty ? Uri.base : Uri.parse(_apiBaseUrl);
  runApp(App(caseRepository: HttpCaseRepository(baseUri: baseUri)));
}
