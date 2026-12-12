# Observed website authentication

Observed in the user-approved browser session on 2026-12-12. No credential, digest, cookie value, or session token is recorded here.

1. The browser opened `GET /cgi-bin/login.asp`. The page contains a `configform` with `username`, `password`, and a Login button. The form declares GET, but the Login button calls JavaScript `submitform()`; the form was not observed being submitted.
2. The page loads `/sha256.js`. In `submitform()`, the website calls `sha256_digest(username.value)` and `sha256_digest(password.value)`. It writes the resulting digests into cookies named `uid` and `psw`, then calls `top.location.replace('/cgi-bin/reqLogin')`.
3. After the supplied local credentials were entered and Login clicked, the browser reached `/cgi-bin/index.asp`. That page loaded `status.asp`, `navigation-status.asp`, `status_deviceinfo.asp`, and other frames, and displayed the administration interface.

This confirms the browser-side cookie construction and successful navigation in this session. The exact `reqLogin` response status, redirect chain, additional server cookies, session expiry behavior, and native URLSession behavior were not captured. A successful browser login does not by itself verify the app's existing `CookieDigestAuth` and `SessionState` integration.

The native app currently stores credentials in Keychain but its Dashboard and Diagnostics GET probes do not send them. They must continue to report authentication as Unverified until an app login exchange is implemented and validated. Do not use HTTP 200 or 401 alone as proof of accepted or rejected credentials.
