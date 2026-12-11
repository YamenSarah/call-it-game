import 'package:app/account/data/account_repository.dart';
import 'package:app/app/app.dart';
import 'package:app/app/environment.dart';
import 'package:app/audio/sound_player.dart';
import 'package:app/avatar/data/avatar_repository.dart';
import 'package:app/daily_case/data/case_repository.dart';
import 'package:app/diagnosis/data/diagnosis_repository.dart';
import 'package:app/league/data/league_repository.dart';
import 'package:app/observability/sentry_setup.dart';
import 'package:app/settings/data/settings_repository.dart';
import 'package:app/stats/data/stats_repository.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// The API base URL. On the web build it defaults to the page's own origin,
/// because the server serves the app. Override with
/// `--dart-define=API_BASE_URL=http://localhost:8080` for local dev.
const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

Future<void> main() async {
  // Plain paths instead of #/, so the office can drop ?league= from the
  // address once an invite link is read (see OfficePage).
  usePathUrlStrategy();
  final baseUri = _apiBaseUrl.isEmpty ? Uri.base : Uri.parse(_apiBaseUrl);
  // An invite link is the game's address with ?league=CODE.
  final inviteCode = Uri.base.queryParameters['league'];
  await runWithSentry(() {
    // Records API calls as spans and reports failed requests to Sentry.
    // Without a DSN it behaves like a plain http.Client.
    final client = SentryHttpClient();
    return App(
      caseRepository: HttpCaseRepository(
        baseUri: baseUri,
        client: client,
        // `/?case=<id>` plays one case from staging's preview (`/preview`).
        previewCaseId: Uri.base.queryParameters['case'],
      ),
      diagnosisRepository: HttpDiagnosisRepository(
        baseUri: baseUri,
        client: client,
      ),
      statsRepository: HttpStatsRepository(baseUri: baseUri, client: client),
      settingsRepository: PrefsSettingsRepository(),
      leagueRepository: HttpLeagueRepository(baseUri: baseUri, client: client),
      avatarRepository: HttpAvatarRepository(baseUri: baseUri, client: client),
      accountRepository: HttpAccountRepository(
        baseUri: baseUri,
        client: client,
      ),
      // Staging builds only; production never shows the debug tools.
      debugTools: kDebugTools,
      inviteCode: inviteCode,
      soundPlayer: AudioSoundPlayer(),
    );
  });
}
