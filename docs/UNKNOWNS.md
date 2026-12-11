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
