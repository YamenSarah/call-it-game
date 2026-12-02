### Added

- **Sentry for the server and the web app.** Errors, traces and logs go to the `call-it-server`
  and `call-it-app` projects, tagged with the Railway environment and commit. No request bodies,
  cookies or user fields are sent. Off without `SENTRY_DSN` / `SENTRY_DSN_APP` (PR #4).

### Changed

- **The AI review authenticates with workload identity federation.** `claude-review.yml` swaps
  the job's GitHub OIDC token for a short-lived Claude token, so the repo holds no API key
  (PR #4).
