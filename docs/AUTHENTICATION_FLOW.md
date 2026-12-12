# Observed website authentication

Observed in the user-approved browser session on 2026-12-12. No credential, digest, cookie value, or session token is recorded here.

1. The browser opened `GET /cgi-bin/login.asp`. The page contains a `configform` with `username`, `password`, and a Login button. The form declares GET, but the Login button calls JavaScript `submitform()`; the form was not observed being submitted.
2. The page loads `/sha256.js`. In `submitform()`, the website calls `sha256_digest(username.value)` and `sha256_digest(password.value)`. It writes the resulting digests into cookies named `uid` and `psw`, then calls `top.location.replace('/cgi-bin/reqLogin')`.
3. After the supplied local credentials were entered and Login clicked, the browser reached `/cgi-bin/index.asp`. That page loaded `status.asp`, `navigation-status.asp`, `status_deviceinfo.asp`, and other frames, and displayed the administration interface.

This confirms the browser-side cookie construction and successful navigation in this session. The exact `reqLogin` response status, redirect chain, additional server cookies, session expiry behavior, and native URLSession behavior were not captured. A successful browser login does not by itself verify the app's existing `CookieDigestAuth` and `SessionState` integration.

Diagnostics now offers an explicit sign-in followed by a protected Device Info GET. The ordinary probe stays available. The check first records anonymous denial or a login page. Only a subsequent HTTP 200 with observed Device Info markers after the login attempt is reported as signed in. The attempt uses an in-memory session for the login and verification requests. Dashboard session reuse, expiry handling and physical iOS verification remain pending.
