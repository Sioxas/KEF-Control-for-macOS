import Foundation

enum Input: String, CaseIterable, Sendable {
    case usb, wifi, bluetooth, tv, optical, analog, coaxial
    var labelKey: String {
        switch self {
        case .usb: "USB-C"
        case .wifi: "Wi-Fi"
        case .bluetooth: "Bluetooth"
        case .tv: "HDMI ARC"
        case .optical: "Optical"
        case .analog: "AUX"
        case .coaxial: "Coaxial"
        }
    }
}

struct Device: Equatable, Identifiable, Sendable {
    let host: String
    var name: String
    var model: String
    var id: String { host }
    var family: String {
        switch model.uppercased().filter({ $0.isLetter || $0.isNumber }) {
        case "SP4041", "LSXII", "LSX2": "LSX II"
        case "SP4077", "LSXIILT", "LSX2LT": "LSX II LT"
        case "SP4025", "LS50WII", "LS50W2", "LS50WIRELESSII": "LS50 Wireless II"
        case "SP4017", "LS60W", "LS60", "LS60WIRELESS": "LS60 Wireless"
        case "SP4083", "XIO": "XIO"
        case "SP4042", "LSLUXE", "LUXE": "LS LUXE"
        default: model
        }
    }
    var inputs: [Input] {
        switch family {
        case "LSX II": [.usb, .wifi, .bluetooth, .tv, .optical, .analog]
        case "LSX II LT": [.usb, .wifi, .bluetooth, .tv, .optical]
        case "LS50 Wireless II", "LS60 Wireless", "LS LUXE": [.wifi, .bluetooth, .tv, .optical, .coaxial, .analog]
        case "XIO": [.wifi, .bluetooth, .tv, .optical]
        default: Input.allCases
        }
    }
    static func address(_ text: String) -> String? {
        let host = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            .trimmingCharacters(in: CharacterSet(charactersIn: "."))
        var addr = in_addr()
        if inet_pton(AF_INET, host, &addr) == 1 { return host }
        guard host.count <= 253, host.hasSuffix(".local"),
              host.split(separator: ".", omittingEmptySubsequences: false).allSatisfy({
                (1...63).contains($0.count) && $0.first != "-" && $0.last != "-" &&
                $0.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }
              }) else { return nil }
        return host
    }
}

struct Reading: Equatable, Sendable {
    var volume: Int
    var muted: Bool
    var source: String
    var standby: Bool { source == "standby" }
}

enum Command: Sendable {
    case volume(Int), mute(Bool), source(Input)
    var path: String {
        switch self {
        case .volume: "player:volume"
        case .mute: "settings:/mediaPlayer/mute"
        case .source: "settings:/kef/play/physicalSource"
        }
    }
    var value: [String: Any] {
        switch self {
        case .volume(let v): ["type": "i32_", "i32_": min(100,max(v,0))]
        case .mute(let m): ["type": "bool_", "bool_": m]
        case .source(let s): ["type": "kefPhysicalSource", "kefPhysicalSource": s.rawValue]
        }
    }
    func matches(_ state: Reading) -> Bool {
        switch self {
        case .volume(let v): v == state.volume
        case .mute(let m): m == state.muted
        case .source(let s): s.rawValue == state.source
        }
    }
}

enum KEFError: Error {
    case invalid, rejected, mismatch
    var messageKey: String {
        switch self {
        case .invalid: "Invalid response from the speaker."
        case .rejected: "The speaker rejected the command."
        case .mismatch: "Change failed. Speaker state restored."
        }
    }
}

private final class DirectConnection: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

struct KEF: Sendable {
    let host: String
    var port = 80
    private static let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.requestCachePolicy = .reloadIgnoringLocalCacheData
        c.timeoutIntervalForRequest = 3
        c.timeoutIntervalForResource = 5
        c.connectionProxyDictionary = [:]
        c.urlCache = nil
        return URLSession(configuration: c, delegate: DirectConnection(), delegateQueue: nil)
    }()

    private func request(_ path: String, write: Command? = nil) async throws -> Data {
        guard Device.address(host) == host else { throw KEFError.invalid }
        var c = URLComponents()
        c.scheme = "http"
        c.host = host
        c.port = port
        c.path = write == nil ? "/api/getData" : "/api/setData"
        if write == nil {
            c.queryItems = [.init(name: "path", value: path), .init(name: "roles", value: "value")]
        }
        guard let url = c.url else { throw KEFError.invalid }
        var req = URLRequest(url: url)
        if let write {
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: [
                "path": path, "role": "value", "value": write.value
            ])
        }
        let (data, raw) = try await Self.session.data(for: req)
        guard let response = raw as? HTTPURLResponse, (200..<300).contains(response.statusCode),
              data.count < 65536 else { throw write == nil ? KEFError.invalid : KEFError.rejected }
        return data
    }

    private func read<T>(_ path: String, _ key: String) async throws -> T {
        let data = try await request(path)
        guard let rows = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
              let row = rows.first, row["type"] as? String == key, let value = row[key] as? T
        else { throw KEFError.invalid }
        return value
    }

    func identify() async throws -> Device {
        async let model: String = read("settings:/kef/host/modelName", "string_")
        async let name: String = read("settings:/deviceName", "string_")
        let device = try await Device(host: host, name: name, model: model)
        guard !device.model.isEmpty else { throw KEFError.invalid }
        return device
    }

    func snapshot() async throws -> Reading {
        async let source: String = read(Command.source(.usb).path, "kefPhysicalSource")
        async let volume: Int = read(Command.volume(0).path, "i32_")
        async let muted: Bool = read(Command.mute(false).path, "bool_")
        let state = try await Reading(volume: volume, muted: muted, source: source)
        guard (0...100).contains(state.volume), !state.source.isEmpty else { throw KEFError.invalid }
        return state
    }

    func send(_ command: Command) async throws {
        let data = try await request(command.path, write: command)
        if let result = try? JSONSerialization.jsonObject(with: data) as? [String:Any], result["error"] != nil {
            throw KEFError.rejected
        }
    }
}
