### Added

- **Reset account in Settings.** Asks first, then starts the player over: the new
  `POST /api/me/reset` drops the guest cookie, the device's stored settings are cleared and the
  page reloads. The old guest's plays and leagues stay in the database, unreachable, so leagues
  it created keep working for the other members.
- **Staging debug tools in Settings.** A Debug section, only in staging builds, cycles the bedside
  patient through the new set of eight patients (or back to the case's own). Nothing is saved; a
  reload undoes it. The web build gets `--dart-define=APP_ENVIRONMENT` from Railway's
  `RAILWAY_ENVIRONMENT_NAME`; production never shows the section.
