/**
 * Paths that get the Flutter shell (index.html): pages, never files or API
 * calls. A missing file, meaning anything under /assets/ or a last segment
 * with a dot, must 404: an audio player or image decoder handed the HTML
 * shell fails silently instead.
 */
export const spaRoute = /^\/(?!api\/|assets\/)(?:[^.]*\/)*[^./]*$/;
