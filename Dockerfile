# syntax=docker/dockerfile:1
# One image: the Flutter web build plus the Node API/game server that serves it.

# ---- Flutter web build ----
FROM debian:bookworm-slim AS web
ARG FLUTTER_VERSION=3.50.1
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils \
 && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
  | tar -xJ -C /opt \
 && git config --global --add safe.directory /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
WORKDIR /src/app
COPY app/pubspec.yaml app/pubspec.lock ./
RUN flutter pub get
COPY app/ ./
# Sentry settings and the environment name (staging shows the debug tools in
# Settings) compiled into the web build. Railway passes service variables
# (and its own RAILWAY_* variables) as build args when they are declared here.
# All empty means Sentry is off.
ARG SENTRY_DSN_APP=""
ARG SENTRY_TRACES_SAMPLE_RATE=""
ARG RAILWAY_ENVIRONMENT_NAME=""
ARG RAILWAY_GIT_COMMIT_SHA=""
# Self-host CanvasKit (no gstatic CDN) and hash file names so deploys bust caches.
RUN flutter build web --release --no-web-resources-cdn --web-content-hash \
      --dart-define=SENTRY_DSN="${SENTRY_DSN_APP}" \
      --dart-define=SENTRY_ENVIRONMENT="${RAILWAY_ENVIRONMENT_NAME}" \
      --dart-define=SENTRY_RELEASE="${RAILWAY_GIT_COMMIT_SHA}" \
      --dart-define=SENTRY_TRACES_SAMPLE_RATE="${SENTRY_TRACES_SAMPLE_RATE}" \
      --dart-define=APP_ENVIRONMENT="${RAILWAY_ENVIRONMENT_NAME}"

# ---- Server build ----
FROM node:24-bookworm-slim AS server
WORKDIR /src/server
COPY server/package.json server/package-lock.json ./
RUN npm ci
COPY server/ ./
RUN npm run build && npm prune --omit=dev

# ---- Runtime ----
FROM node:24-bookworm-slim
ENV NODE_ENV=production PORT=8080
WORKDIR /srv
COPY --from=server /src/server/package.json server/package.json
COPY --from=server /src/server/node_modules server/node_modules
COPY --from=server /src/server/dist server/dist
COPY shared/ shared/
COPY --from=web /src/app/build/web app/build/web
USER node
EXPOSE 8080
CMD ["node", "--import", "./server/dist/instrument.js", "server/dist/index.js"]
