import Foundation

public struct DeviceInfo: Sendable, Equatable {
    public let model: String?
    public let serialNumber: String?
    public let gponSerial: String?
    public let uptime: String?
    public let cpuUsage: String?
}

public enum DeviceInfoParser {
    public static func parse(_ response: ModemResponse) -> DeviceInfo? {
        guard response.statusCode == 200, response.path == "status_deviceinfo.asp", !LoginPageDetector.isLoginPage(response.body) else { return nil }
        let page = JSVariableParser().parse(response.body, path: response.path, sensitive: true)
        return DeviceInfo(model: page.variables["model_name"], serialNumber: page.variables["serial_number"], gponSerial: page.variables["gpon_sn"], uptime: page.variables["up_time"], cpuUsage: page.variables["cpu_usage"])
    }
}
