# Observed web requests and page paths

This reference records browser-observed navigation, not a complete native API contract. No credentials, cookies, tokens, response bodies, or private modem values are included.

## Session and frames

| Method or trigger | Path | Evidence | Write risk |
| --- | --- | --- | --- |
| Browser GET | `/cgi-bin/login.asp` | Login page loaded; `configform` has username/password and button calling `submitform()` | No configuration write observed |
| JavaScript navigation after cookie creation | `/cgi-bin/reqLogin` | Literal target in observed login script | Login/session transition; no configuration change observed |
| Browser landing | `/cgi-bin/index.asp` | URL after successful browser login | Read-only container |
| Frame load | `/cgi-bin/status.asp`, `/cgi-bin/navigation-status.asp`, `/cgi-bin/status_deviceinfo.asp`, `/cgi-bin/refresh.asp` | Frame `src` attributes on landing page | Page load only |
| Status navigation | `/cgi-bin/devicetable.asp`, `/cgi-bin/wirelessSignal.asp` | Visible links and page load | Page load only |

The full visible page-path list is in [WEB_INTERFACE_INVENTORY.md](WEB_INTERFACE_INVENTORY.md). Navigation links were observed as GET page loads. This does not authorize reproducing a page's form submission.

## Observed response structure

- The site uses HTML frames, tables, forms, inline JavaScript, and some shared scripts.
- `devicetable.asp` displayed a client table with index, name, local IP, MAC, connection type, roaming, expiry, realtime speed, and speed-test columns.
- `wirelessSignal.asp` displayed separate 2.4G and 5G tables with RSSI, rate, SSID, and standard columns.
- `status_deviceinfo.asp` displayed device, GPON, LAN, and WAN sections. The page also contains connection controls; these were not used.
- Exact raw response encodings, field-to-variable mappings, refresh requests, and session cookies remain to be established before native data parsing is called complete.
