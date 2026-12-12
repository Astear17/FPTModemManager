# Web interface inventory

Observed in a user-approved browser session at `https://192.168.1.1` on 2026-12-12. Login reached `/cgi-bin/index.asp`, which uses separate header, navigation, main, and refresh frames. The page links below were opened through the visible navigation unless marked hidden. This inventory records labels and control names only; no credentials, session values, serial numbers, MAC addresses, SSIDs, IP addresses, or response bodies are included.

"Hidden" means the link existed in the navigation DOM but was not visible in this session. It was not opened. "Action" means the page has a control that may modify modem state; no such control was activated.

| Section | Page | Main-frame path | Observed fields / tables | Controls | Classification |
| --- | --- | --- | --- | --- | --- |
| Status | Device Info | `/cgi-bin/status_deviceinfo.asp` | Device, GPON, LAN IPv4/IPv6, WAN IPv4/IPv6 status; model, firmware, uptime, CPU, memory, link information | Show NAT table, Disconnect, Connect, Reconnect, Refresh | Mixed; connection controls are write actions |
| Status | System Log | `/cgi-bin/status_log_set_and_show.asp` | Log configuration, level, external server state/address/port/protocol | Save | Mixed |
| Status | Statistics | `/cgi-bin/status_statistics.asp` | Traffic/transmit counters and errors | Refresh | Read-only refresh |
| Status | Ethernet Status | `/cgi-bin/EthernetStatus.asp` | Port rows 1–4 | Refresh | Read-only refresh |
| Status | Device Table | `/cgi-bin/devicetable.asp` | Client list: index, device name, IP, MAC, connection type, roaming, expiry, realtime speed, speed test | Test, Refresh | Mixed; speed test is an action |
| Status | Wireless Signal | `/cgi-bin/wirelessSignal.asp` | 2.4G/5G client tables: index, name, IP, MAC, RSSI1/2, rate, SSID, standard | Refresh | Read-only refresh |
| Network | Quick Start | `/cgi-bin/home_wizard.asp` | Wizard introduction | Run Wizard | Configuration |
| Network | Internet | `/cgi-bin/home_wan.asp` | WAN gateway/service/binding, IP version, DHCP/static/PPPoE, VLAN, NAT, DNS, DS-Lite | New, Manual, Save, Delete Connection | Configuration |
| Network | LAN | `/cgi-bin/home_lan.asp` | LAN/alias IP, mask, snooping, NAT session, DHCP pool/lease/DNS, reservations | Save | Configuration |
| Network | Host SSID | `/cgi-bin/wifi_basic.asp` | Band steering; 2.4G and 5G enable, broadcast, 802.11r, SSID, authentication, encryption, passphrase | Save | Configuration |
| Network | Guest Wi-Fi | `/cgi-bin/wifi_guest.asp` | 2.4G/5G enable, broadcast, SSID, authentication, encryption, passphrase | Save | Configuration |
| Network | IOT SSID | `/cgi-bin/wifi5.asp` | 2.4G/5G IoT SSID enable, broadcast, name, passphrase | Save | Configuration |
| Network | Wi-Fi Advanced | `/cgi-bin/wifi_advaced.asp` | Radio enable, mode, bandwidth, channel, utilization; DFS/OFDMA/MU-MIMO/UPASD/TWT | Save | Configuration |
| Network | WiFi Diagnose | `/cgi-bin/wifi_diagnose.asp` | Auto-optimize schedule and diagnostic result | Diagnose, Optimize, Save | Mixed; Diagnose/Optimize behavior needs review |
| Network | NAT | `/cgi-bin/adv_nat_top.asp` | NAT type, DMZ, virtual server, port triggering rules | Add / Apply | Configuration |
| Network | QoS | `/cgi-bin/adv_qos.asp` | QoS state, bandwidth, discipline, weights, rule filters and queues | Save, Summary, Add, Delete | Configuration |
| Network | Mesh Setting | `/cgi-bin/mesh_basic_setting.asp` | Mesh state, synchronization, topology, role | Save, Mesh Networking Start | Configuration |
| Network | Mesh Topology | `/cgi-bin/mesh_topo.asp` | Mesh topology and role | Save, Mesh Networking Start, Refresh | Mixed |
| Network | WiFi Surrounding | `/cgi-bin/wifi_surrounding.asp` | 2.4G/5G neighboring network tables | Scan 2.4GHz, Scan 5GHz | Active scan; not executed |
| Access | UPnP | `/cgi-bin/access_upnp.asp` | UPnP state and list | Save | Configuration |
| Access | DDNS | `/cgi-bin/access_ddns.asp` | Provider, host, account, reported address | Save | Configuration |
| Access | CWMP | `/cgi-bin/access_cwmp.asp` | Hidden navigation link | — | Not inspected |
| Access | Auth | `/cgi-bin/access_auth.asp` | GPON serial/password controls | Save | Sensitive configuration |
| Access | Parent Control | `/cgi-bin/access_parentalControl.asp` | Time rules, device/MAC, URL filter mode and rules | Add, Save | Configuration |
| Advanced | Firewall | `/cgi-bin/adv_firewall.asp` | Firewall/SPI, remote web/SSH, remote account | Save, Cancel | Configuration |
| Advanced | Routing | `/cgi-bin/adv_routing_table.asp` | Static route destination, mask, gateway, metric, route list | Add | Configuration |
| Advanced | NAT | `/cgi-bin/adv_nat_top.asp` | Hidden here; visible under Network | — | Duplicate navigation |
| Advanced | QoS | `/cgi-bin/adv_qos.asp` | Hidden here; visible under Network | — | Duplicate navigation |
| Advanced | PortBinding | `/cgi-bin/adv_portbinding.asp` | Hidden navigation link | — | Not inspected |
| Advanced | ALG Switch | `/cgi-bin/adv_nat_alg_switch.asp` | RTSP, L2TP, PPTP, IPSEC, SIP, H323 toggles | Save, Cancel | Configuration |
| Maintenance | Administration | `/cgi-bin/tools_admin.asp` | Admin password change | Save | Sensitive configuration |
| Maintenance | Time Zone | `/cgi-bin/tools_time.asp` | Manual/NTP time and timezone controls | Save, Cancel | Configuration |
| Maintenance | Firmware | `/cgi-bin/tools_update.asp` | Firmware upload, config restore/download | Upgrade, Restore, Download | Dangerous configuration; download not tested |
| Maintenance | SysRestart | `/cgi-bin/tools_system.asp` | Restart/reset controls | Reboot, Reset, Partial Reset | Dangerous configuration |
| Maintenance | Diagnostics | `/cgi-bin/tools_test.asp` | Ping, traceroute, DNS lookup, packet capture, mirror, diagnostic log | Start, Stop, Save | Active tests and configuration; not executed |
| Maintenance | WiFi Timer | `/cgi-bin/tools_wifitimer.asp` | Enable, start/end time, weekdays | Save | Configuration |
| Maintenance | Reboot Timer | `/cgi-bin/tools_reboottimer.asp` | Enable, time, weekdays | Save | Configuration |
| Maintenance | Connection Tracking | `/cgi-bin/con_tracking.asp` | Tracking state | Start, Save | Active/configuration |
| Maintenance | Show History | `/cgi-bin/history.asp` | Reboot, upgrade, radar history tables | Refresh, More, Less | Read-only navigation |
| Help | Status | `/cgi-bin/help_status.asp` | Status help | — | Read-only |
| Help | Network | `/cgi-bin/help_interface.asp` | Network help | — | Read-only |
| Help | Access | `/cgi-bin/help_access.asp` | Access help | — | Read-only |
| Help | Advanced | `/cgi-bin/help_advanced.asp` | Advanced help | — | Read-only |
| Help | Maintenance | `/cgi-bin/help_maintenance.asp` | Maintenance help | — | Read-only |

## Structure and limits

- The visible top navigation is Status, Network, Access, Advanced, Maintenance, Help. There were 44 navigation entries including duplicates and hidden links.
- The login page is `/cgi-bin/login.asp`. The main landing frame after login was `/cgi-bin/status_deviceinfo.asp`.
- Most pages contain HTML forms and inline scripts. On Device Info, the observed form action is `/cgi-bin/status_deviceinfo.asp` with method POST. On Device Table and Wireless Signal, the observed form action is `/cgi-bin/Devicetable.asp` with method POST. No form was submitted during inspection.
- The Device Table page includes `/general.js`, `/jsl.js`, and `/ip.js`; other pages may use inline JavaScript. Dynamic refresh mechanisms and response formats have not yet been fully captured.
- A page loading in the browser does not establish that the native app can authenticate or parse it. Native physical-modem verification remains pending.
