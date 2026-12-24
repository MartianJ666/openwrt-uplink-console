# Security notes

The browser UI is not an authentication boundary. Deploy it only behind the
router's authenticated administration service. The API adapter must enforce
the active management session, reject cross-origin state-changing requests,
validate all JSON fields, and return bounded error messages.

The frontend never stores Wi-Fi credentials in browser persistence. It clears
the password input immediately after submitting, but the request necessarily
contains the password in transit to the same-origin API. Use HTTPS where the
router management environment supports it and do not log request bodies.

The portal URL is untrusted input. The UI only creates links for HTTP or HTTPS
and opens them with `noopener noreferrer`. The backend should prefer a
configured local portal-relay URL and must not turn this console into an
arbitrary URL fetcher or command execution interface.

This source tree intentionally excludes the device-specific CGI backend used
by the original local dashboard. That backend has broader privileges and is
not an acceptable public adapter as-is.
