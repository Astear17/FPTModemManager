import SwiftUI

private struct ModemWebFeature: Identifiable {
    let section: String
    let title: String
    let path: String
    let information: String
    let actions: String

    var id: String { section + path }
    var actionNames: [String] {
        actions.split(separator: "|").map(String.init)
    }
}

private enum ModemWebCatalog {
    static let sections = ["Status", "Network", "Access", "Advanced", "Maintenance", "Help"]
    static let features: [ModemWebFeature] = [
        .init(section: "Status", title: "Device Info", path: "status_deviceinfo.asp", information: "Device, GPON, LAN and WAN status; model, firmware, uptime, CPU and memory.", actions: "Show NAT table|Disconnect|Connect|Reconnect|Refresh"),
        .init(section: "Status", title: "System Log", path: "status_log_set_and_show.asp", information: "Log configuration, level, external server and log content.", actions: "Save"),
        .init(section: "Status", title: "Statistics", path: "status_statistics.asp", information: "Traffic counters, errors and drops.", actions: "Refresh"),
        .init(section: "Status", title: "Ethernet Status", path: "EthernetStatus.asp", information: "Status for Ethernet ports 1–4.", actions: "Refresh"),
        .init(section: "Status", title: "Device Table", path: "devicetable.asp", information: "Client name, local IP, MAC, connection type, roaming, expiry and speed.", actions: "Test|Refresh"),
        .init(section: "Status", title: "Wireless Signal", path: "wirelessSignal.asp", information: "2.4G and 5G clients, RSSI, rate, SSID and wireless standard.", actions: "Refresh"),
        .init(section: "Network", title: "Quick Start", path: "home_wizard.asp", information: "Router setup wizard.", actions: "Run Wizard"),
        .init(section: "Network", title: "Internet", path: "home_wan.asp", information: "WAN service, binding, IP version, DHCP, PPPoE, VLAN, NAT, DNS and DS-Lite.", actions: "New|Manual|Save|Delete Connection"),
        .init(section: "Network", title: "LAN", path: "home_lan.asp", information: "LAN IP, subnet, DHCP pool, lease, DNS and reservations.", actions: "Save"),
        .init(section: "Network", title: "Host SSID", path: "wifi_basic.asp", information: "Band steering and 2.4G/5G SSID, broadcast, authentication and encryption.", actions: "Save"),
        .init(section: "Network", title: "Guest Wi-Fi", path: "wifi_guest.asp", information: "2.4G/5G guest SSID, broadcast, authentication and encryption.", actions: "Save"),
        .init(section: "Network", title: "IOT SSID", path: "wifi5.asp", information: "2.4G/5G IoT SSID and broadcast settings.", actions: "Save"),
        .init(section: "Network", title: "Wi-Fi Advanced", path: "wifi_advaced.asp", information: "Radio mode, bandwidth, channel, DFS, OFDMA, MU-MIMO, UPASD and TWT.", actions: "Save"),
        .init(section: "Network", title: "WiFi Diagnose", path: "wifi_diagnose.asp", information: "Auto-optimize schedule and diagnostic result.", actions: "Diagnose|Optimize|Save"),
        .init(section: "Network", title: "NAT", path: "adv_nat_top.asp", information: "NAT type, DMZ, virtual server and port triggering rules.", actions: "Apply|Add"),
        .init(section: "Network", title: "QoS", path: "adv_qos.asp", information: "Bandwidth, discipline, queues and traffic rules.", actions: "Save|Summary|Add|Delete"),
        .init(section: "Network", title: "Mesh Setting", path: "mesh_basic_setting.asp", information: "Mesh state, synchronization, topology and role.", actions: "Save|Mesh Networking Start"),
        .init(section: "Network", title: "Mesh Topology", path: "mesh_topo.asp", information: "Mesh topology and device role.", actions: "Save|Mesh Networking Start|Refresh"),
        .init(section: "Network", title: "WiFi Surrounding", path: "wifi_surrounding.asp", information: "Nearby 2.4G and 5G wireless network tables.", actions: "Scan 2.4GHz|Scan 5GHz"),
        .init(section: "Access", title: "UPnP", path: "access_upnp.asp", information: "UPnP state and mapping list.", actions: "Save"),
        .init(section: "Access", title: "DDNS", path: "access_ddns.asp", information: "Provider, host, account and reported address.", actions: "Save"),
        .init(section: "Access", title: "CWMP", path: "access_cwmp.asp", information: "Navigation link hidden in the inspected session; page not inspected.", actions: ""),
        .init(section: "Access", title: "Auth", path: "access_auth.asp", information: "GPON serial and password controls. Sensitive values are not shown.", actions: "Save"),
        .init(section: "Access", title: "Parent Control", path: "access_parentalControl.asp", information: "Time rules, device restrictions and URL filtering.", actions: "Add|Save"),
        .init(section: "Advanced", title: "Firewall", path: "adv_firewall.asp", information: "Firewall, SPI, remote web and SSH access.", actions: "Save|Cancel"),
        .init(section: "Advanced", title: "Routing", path: "adv_routing_table.asp", information: "Static route destination, mask, gateway and metric.", actions: "Add"),
        .init(section: "Advanced", title: "PortBinding", path: "adv_portbinding.asp", information: "Navigation link hidden in the inspected session; page not inspected.", actions: ""),
        .init(section: "Advanced", title: "ALG Switch", path: "adv_nat_alg_switch.asp", information: "RTSP, L2TP, PPTP, IPSEC, SIP and H323 switches.", actions: "Save|Cancel"),
        .init(section: "Maintenance", title: "Administration", path: "tools_admin.asp", information: "Administrator password change. No saved value is displayed.", actions: "Save"),
        .init(section: "Maintenance", title: "Time Zone", path: "tools_time.asp", information: "Manual or NTP time and timezone.", actions: "Save|Cancel"),
        .init(section: "Maintenance", title: "Firmware", path: "tools_update.asp", information: "Firmware upgrade and configuration backup or restore.", actions: "Upgrade|Restore|Download"),
        .init(section: "Maintenance", title: "SysRestart", path: "tools_system.asp", information: "Restart and reset operations.", actions: "Reboot|Reset|Partial Reset"),
        .init(section: "Maintenance", title: "Diagnostics", path: "tools_test.asp", information: "Ping, traceroute, DNS lookup, packet capture, mirror and diagnostic log.", actions: "Start|Stop|Save"),
        .init(section: "Maintenance", title: "WiFi Timer", path: "tools_wifitimer.asp", information: "Wi-Fi enable schedule.", actions: "Save"),
        .init(section: "Maintenance", title: "Reboot Timer", path: "tools_reboottimer.asp", information: "Scheduled reboot.", actions: "Save"),
        .init(section: "Maintenance", title: "Connection Tracking", path: "con_tracking.asp", information: "Connection tracking state.", actions: "Start|Save"),
        .init(section: "Maintenance", title: "Show History", path: "history.asp", information: "Reboot, upgrade and radar detection history.", actions: "Refresh|More|Less"),
        .init(section: "Help", title: "Status", path: "help_status.asp", information: "Status help content.", actions: ""),
        .init(section: "Help", title: "Network", path: "help_interface.asp", information: "Network help content.", actions: ""),
        .init(section: "Help", title: "Access", path: "help_access.asp", information: "Access help content.", actions: ""),
        .init(section: "Help", title: "Advanced", path: "help_advanced.asp", information: "Advanced help content.", actions: ""),
        .init(section: "Help", title: "Maintenance", path: "help_maintenance.asp", information: "Maintenance help content.", actions: "")
    ]
}

struct ModemFeatureCatalogView: View {
    var body: some View {
        List {
            Section {
                Text("Observed on the modem website. Native data and configuration actions are being implemented in stages.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            ForEach(ModemWebCatalog.sections, id: \.self) { section in
                Section(section) {
                    ForEach(ModemWebCatalog.features.filter { $0.section == section }) { feature in
                        NavigationLink(feature.title) {
                            ModemFeatureDetailView(feature: feature)
                        }
                    }
                }
            }
        }
        .navigationTitle("Modem features")
    }
}

private struct ModemFeatureDetailView: View {
    let feature: ModemWebFeature

    var body: some View {
        Form {
            Section("Observed website page") {
                LabeledContent("Section", value: feature.section)
                LabeledContent("Path", value: "/cgi-bin/" + feature.path)
                Text(feature.information)
            }
            if !feature.actionNames.isEmpty {
                Section("Website controls") {
                    ForEach(feature.actionNames, id: \.self) { action in
                        Button(action) {}
                            .disabled(true)
                    }
                    Text("Controls are disabled while their request behavior and safety are reviewed.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Section {
                Text("This is a native feature inventory. Live data is shown only after its authenticated request and response are verified.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(feature.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
