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

- The actual login exchange is still unknown. The observed HTTP 200 and HTTP 401 responses from `status_deviceinfo.asp` establish reachability and the latest page status only. Neither proves that stored credentials were sent, accepted, or rejected. Current Dashboard and Diagnostics GET requests send no authentication cookie or login request.
- Before implementing model, firmware, uptime, WAN, connected-device, or Wi-Fi parsers, collect sanitized response bodies for the existing allowlisted GET pages `status_deviceinfo.asp`, `devicetable.asp`, `wifi_basic.asp`, `home_wan.asp`, and `home_lan.asp`. Record each path and HTTP status. Redact passwords, cookies, digest values, tokens, public IPs, MAC addresses, serial numbers, SSIDs, and device names before sharing.
- To implement authentication, provide a sanitized comparison of an unauthenticated page request, the actual successful login exchange, a rejected login, and an expired session. For each step, include request path and method, HTTP status and redirect target path, authentication field names and transformation rules (including any nonce, salt, digest algorithm, or cookie construction), and the specific response signal that distinguishes success from failure or expiry. Include cookie names only when relevant, never values. Redact request and response bodies before sharing; do not provide passwords, cookie values, tokens, digest values, full headers, or raw HAR files. Until this evidence exists, do not use the unverified `CookieDigestAuth` strategy or automatically call `reqLogin`.
- The Dashboard reports the latest read-only HTTP status or transport failure separately from the last successful page-response timestamp. It does not infer modem status, internet connectivity, or authentication from that response. A previous 401 is not evidence that the stored password is incorrect.

## Live website reconnaissance follow-up

- Browser login successfully reached `/cgi-bin/index.asp` after the page script set digest cookies and navigated to `/cgi-bin/reqLogin`. The native app has not reproduced that exchange. Capture the response status/redirect chain and any additional cookie *names* without recording values before treating native authentication as verified.
- Exact HTML response field mappings for the device, client, WAN, LAN, and Wi-Fi screens remain unverified in the native client. The website inventory records visible labels and form names, not secret-bearing response bodies.
- Four navigation links were hidden in this session: Access/CWMP and Advanced/NAT, QoS, PortBinding. NAT and QoS were visible under Network; CWMP and PortBinding were not inspected.
- Configuration form request methods, parameters, validation, and side effects need a separate review before enabling native controls. The physical modem was not modified during reconnaissance.

## Engineering handoff

Diagnostics now has an explicit sign-in check with an anonymous baseline. Verify it on the iPhone, including the returned status and whether the protected page contains the observed DOM identifiers in its raw response. The browser inspection verified the rendered page only. No native failure or expiry signature is confirmed. Next, share a validated session with Dashboard and map device status from a sanitized raw response. Devices and Logs still require integration. Release builds exclude the password resource and reject its presence in the archive. Earlier artifact contents and Git history have not been verified.
## Native monitoring boundary

- Native authentication and the SHA-256 credential-cookie hypothesis still require an owner-controlled iPhone test against the modem.
- Exact response semantics, field units, session expiry timing, and firmware variation for the read-only pages remain unresolved without sanitized real responses.
- Raw Explorer masks known sensitive variable names but cannot prove that an unknown firmware variable is non-sensitive; treat unknown fields cautiously.
