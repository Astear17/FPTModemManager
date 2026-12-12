import Foundation
import CoreFoundation

public enum GBKDecoder {
    public static func decode(_ data: Data) -> String {
        let gb18030 = CFStringConvertIANACharSetNameToEncoding("GB18030" as CFString)
        if gb18030 != kCFStringEncodingInvalidId {
            let encoding = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(gb18030))
            if let value = String(data: data, encoding: encoding) { return value }
        }
        let gbk = CFStringConvertIANACharSetNameToEncoding("GBK" as CFString)
        if gbk != kCFStringEncodingInvalidId {
            let encoding = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(gbk))
            if let value = String(data: data, encoding: encoding) { return value }
        }
        return String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
    }
}
