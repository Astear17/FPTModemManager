# Unknowns

- Real login and cookie behavior, including any server cookies.
- Modem certificate details and whether a local networking ATS exception is needed.
- Session timeout and the role of `refresh.asp`.
- Signal fields in `wirelessSignal.asp`.
- Log line format and rotation behavior.
- Meaning and formats of uncatalogued JavaScript variables.
- Whether uid/psw SHA-256 cookies are accepted by a real modem session; the current implementation is a hypothesis.
- Whether the modem returns additional session cookies on `reqLogin` and how the session expires.
- The modem certificate subject, issuer, validity, and whether system trust succeeds on-device.
- Exact log encoding, format, rotation behavior, and whether log lines can contain sensitive values.

## Phase 3 evidence needed

- The actual login exchange is still unknown. A 200 response from `status_deviceinfo.asp` establishes only that the page responds; it does not prove authentication or reveal its data format.
- Before implementing model, firmware, uptime, WAN, connected-device, or Wi-Fi parsers, collect sanitized response bodies for the existing allowlisted GET pages `status_deviceinfo.asp`, `devicetable.asp`, `wifi_basic.asp`, `home_wan.asp`, and `home_lan.asp`. Record each path and HTTP status. Redact passwords, cookies, digest values, tokens, public IPs, MAC addresses, serial numbers, SSIDs, and device names before sharing.
- To verify login and session expiration, provide a sanitized comparison of the login page, a successful login sequence, a rejected login, and an expired session. Include request paths, methods, response codes, redirects, and names of authentication fields only. Do not include field values, request headers, or raw HAR files.
- The Dashboard currently reports only a real HTTP 200 page response and its timestamp. It does not infer modem status, internet connectivity, or authentication from that response.
