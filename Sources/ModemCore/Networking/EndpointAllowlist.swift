import Foundation

public enum EndpointError: Error, Equatable { case endpointNotAllowed(String) }

public struct EndpointAllowlist: Sendable {
    public static let paths: Set<String> = Set("login.asp reqLogin index.asp status.asp blank.asp refresh.asp OutVariant.asp navigation-status.asp navigation-basic.asp navigation-access.asp navigation-advanced.asp navigation-maintenance.asp status_deviceinfo.asp status_log_set_and_show.asp status_log.cgi status_statistics.asp EthernetStatus.asp devicetable.asp wirelessSignal.asp home_wizard.asp home_wan.asp home_lan.asp wifi_basic.asp wifi_guest.asp wifi5.asp wifi_advaced.asp wifi_diagnose.asp wifi_surrounding.asp mesh_basic_setting.asp mesh_topo.asp adv_nat_top.asp adv_qos.asp adv_firewall.asp adv_routing_table.asp adv_nat_alg_switch.asp access_upnp.asp access_ddns.asp access_auth.asp access_parentalControl.asp tools_admin.asp tools_time.asp tools_update.asp tools_test.asp tools_system.asp tools_wifitimer.asp tools_reboottimer.asp con_tracking.asp history.asp getTracentResult.cgi getNslookupResult.cgi".split(separator: " ").map(String.init))
    public init() {}
    public func validate(_ path: String) throws {
        guard !path.contains(".."), !path.contains("?"), !path.contains("#"), !path.contains("%"), !path.contains("\\"), !path.hasPrefix("/"), Self.paths.contains(path) else { throw EndpointError.endpointNotAllowed(path) }
    }
}
