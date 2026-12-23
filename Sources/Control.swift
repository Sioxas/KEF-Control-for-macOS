import Foundation
import Combine

@MainActor
final class Control: NSObject, ObservableObject {
    @Published var device: Device?
    @Published var reading: Reading?
    @Published var devices: [Device] = []
    @Published var settings = false
    @Published var busy = false
    @Published var language: Language {
        didSet { defaults.set(language.rawValue, forKey: "language") }
    }
    @Published private var messageKey: String?
    var message: String? { messageKey.map(language.text) }
    @Published var switching = false
    @Published var connecting = false
    @Published var searching = false
    private var browser: NetServiceBrowser?
    private var services: [NetService] = []
    private var resolved: [String:String] = [:]
    private var pending: [Command] = []
    private var generation = 0
    private var revision = 0
    private var visible = false
    private var syncing = false
    private var timer: Task<Void,Never>?
    private var expiry: Task<Void,Never>?
    private var searchEnd: Task<Void,Never>?
    private let port: Int
    private let defaults: UserDefaults

    init(port: Int = 80, defaults: UserDefaults = .standard) {
        self.port = port
        self.defaults = defaults
        self.language = Language(rawValue: defaults.string(forKey: "language") ?? "") ?? .system
        super.init()
    }

    private var preferred: String? { defaults.string(forKey: "speakerHost") }

    func show() {
        visible = true
        settings = false
        syncing = device != nil && !busy
        scan()
        if device == nil, let host = preferred { connect(host, manual: false) }
        timer?.cancel()
        timer = Task {
            while !Task.isCancelled {
                if !settings {
                    if device != nil { await refresh(); syncing = false }
                    else if let host = preferred, !connecting { connect(host, manual: false) }
                }
                try? await Task.sleep(for: .seconds(device == nil ? 6 : 2))
            }
        }
    }

    func hide() {
        visible = false
        timer?.cancel()
        stopScan()
    }

    private func stopScan() {
        searchEnd?.cancel()
        browser?.stop()
        browser = nil
        for item in services { item.stop() }
        services.removeAll()
        resolved.removeAll()
        searching = false
    }

    func scan() {
        stopScan()
        devices = []
        let serviceBrowser = NetServiceBrowser()
        browser = serviceBrowser
        serviceBrowser.delegate = self
        searching = true
        serviceBrowser.searchForServices(ofType: "_kef-info._tcp.", inDomain: "local.")
        searchEnd = Task {
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { searching = false }
        }
    }

    private func report(_ text: String?) {
        expiry?.cancel()
        messageKey = text
        if text != nil && device != nil {
            expiry = Task {
                try? await Task.sleep(for: .seconds(5))
                if !Task.isCancelled { messageKey = nil }
            }
        }
    }

    func connect(_ raw: String, manual: Bool = true) {
        guard !busy else { return }
        guard let host = Device.address(raw) else {
            report("Enter an IPv4 address or a .local hostname.")
            return
        }
        generation += 1
        let token = generation
        connecting = true
        report(nil)
        Task {
            defer { if token == generation { connecting = false } }
            do {
                let client = KEF(host: host, port: port)
                let target = try await client.identify()
                let state = try await client.snapshot()
                guard token == generation else { return }
                syncing = false
                device = target
                reading = state
                defaults.set(host, forKey: "speakerHost")
                if manual { settings = false }
            } catch {
                guard token == generation else { return }
                report("Check the speaker address and Local Network access.")
            }
        }
    }

    func refresh() async {
        guard let device, !busy, !connecting else { return }
        let token = generation, version = revision
        do {
            let state = try await KEF(host: device.host, port: port).snapshot()
            guard token == generation, version == revision else { return }
            reading = state
        } catch {
            guard token == generation, version == revision else { return }
            reading = nil
            report("Speaker offline. Reconnecting…")
        }
    }

    func adjust(_ raw: Int) {
        guard let state = reading, !state.standby, !switching, !connecting, !syncing else { return }
        let value = min(100, max(0,raw))
        guard value != state.volume else { return }
        reading?.volume = value
        enqueue(.volume(value))
    }
    func toggleMute() {
        guard let state = reading, !state.standby, !switching, !connecting, !syncing else { return }
        reading?.muted = !state.muted
        enqueue(.mute(!state.muted))
    }
    func select(_ input: Input) {
        guard let state = reading, input.rawValue != state.source, !switching, !connecting, !syncing,
              device?.inputs.contains(input) == true else { return }
        switching = true
        reading?.source = input.rawValue
        enqueue(.source(input))
    }

    // Serialize writes. A drag can generate hundreds of events; retain only the latest unsent level.
    private func enqueue(_ command: Command) {
        guard let device else { return }
        revision += 1
        report(nil)
        if pending.last?.path == command.path { pending.removeLast() }
        pending.append(command)
        guard !busy else { return }
        busy = true
        Task { await drain(KEF(host: device.host, port: port)) }
    }

    private func drain(_ client: KEF) async {
        defer { busy = false; switching = false }
        do {
            var checks = [String:Command]()
            while !pending.isEmpty {
                let command = pending.removeFirst()
                try await client.send(command)
                checks[command.path] = command
                try await Task.sleep(for: .milliseconds(70))
                if !pending.isEmpty { continue }
                // Some inputs take a moment to lock. Never replace newer gestures with an old read.
                for attempt in 0...4 {
                    if attempt > 0 { try await Task.sleep(for: .milliseconds(320)) }
                    if !pending.isEmpty { break }
                    let state = try await client.snapshot()
                    if !pending.isEmpty { break }
                    if checks.values.allSatisfy({ $0.matches(state) }) {
                        reading = state
                        return
                    }
                    if attempt == 4 {
                        reading = state
                        report(KEFError.mismatch.messageKey)
                        return
                    }
                }
            }
        } catch {
            pending.removeAll()
            reading = nil
            reading = try? await client.snapshot()
            report((error as? KEFError)?.messageKey ?? "Check your network and try again.")
        }
    }
}

extension Control: @preconcurrency NetServiceBrowserDelegate, @preconcurrency NetServiceDelegate {
    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        guard browser === self.browser else { return }
        services.append(service)
        service.delegate = self
        service.resolve(withTimeout: 4)
    }
    func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {
        guard browser === self.browser else { return }
        if let host = resolved.removeValue(forKey: service.name) { devices.removeAll { $0.host == host } }
        services.removeAll { $0.name == service.name }
    }
    func netServiceDidResolveAddress(_ service: NetService) {
        guard visible, services.contains(where: { $0 === service }),
              let host = Device.address(service.hostName ?? ""), host.hasSuffix(".local") else { return }
        let txt = NetService.dictionary(fromTXTRecord: service.txtRecordData() ?? Data())
        func field(_ key: String) -> String? { txt[key].flatMap { String(data: $0, encoding: .utf8) } }
        let item = Device(host: host, name: field("name") ?? host, model: field("modelName") ?? "KEF")
        resolved[service.name] = host
        devices.removeAll { $0.host == host }
        devices.append(item)
        searching = false
        if !connecting && device == nil && (preferred == nil || preferred == host) && !settings {
            connect(host, manual: false)
        }
    }
}
