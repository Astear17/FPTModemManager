# Feature matrix

Status is based on the live browser reconnaissance of 2026-12-12 and the current native app. "Inspected" means the visible modem page was opened; it does not mean its network contract is understood. Configuration actions remain disabled pending user review.

| Feature group | Inspected | Request/response understood | Native implementation | Fixture tested | Physical native app tested | Pending review |
| --- | --- | --- | --- | --- | --- | --- |
| Website login | Yes | Browser cookie-hash navigation observed; server response details partial | Existing digest helper only; no verified app login | Digest helper tested | No | Native login behavior |
| Device status / Dashboard | Yes | Page labels observed; data format partial | HTTP probe only | Probe tests | No | Parsing and authenticated fetch |
| Traffic / Ethernet status | Yes | No | Catalog only | No | No | Response schema |
| Connected devices / wireless signal | Yes | Table columns observed; response format partial | Catalog only | Synthetic parser fixture only | No | Authenticated response parsing |
| System log / histories | Yes | No | Catalog only | Synthetic log fixture only | No | Response schema |
| WAN / LAN / DHCP | Yes | Form labels observed; response format partial | Catalog only; writes disabled | Synthetic page fixture only | No | Request contract and write design |
| Host / guest / IoT Wi-Fi | Yes | Form labels observed; response format partial | Catalog only; writes disabled | Synthetic page fixture only | No | Request contract and write design |
| Advanced Wi-Fi / mesh / QoS / NAT | Yes | Form labels observed only | Catalog only; writes disabled | No | No | Request contract and write design |
| Access / security / firewall / routing | Yes, except hidden CWMP and PortBinding | Form labels observed only | Catalog only; writes disabled | No | No | Request contract and write design |
| Maintenance / diagnostics / timers | Yes | Form labels observed only | Catalog only; writes disabled | No | No | Safety review before any action |
| Help | Yes | Static pages observed | Catalog only | No | No | None for read-only help |

The app must not treat this catalog as proof that a feature works. A feature becomes implemented only when its typed response mapping and native behavior are verified.
