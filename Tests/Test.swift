import Foundation

@main @MainActor struct Verify {
    static func settle(_ c: Control) async throws {
        for _ in 0..<450 {
            if !c.connecting && !c.busy { return }
            try await Task.sleep(for:.milliseconds(20))
        }
        fatalError("Request did not finish")
    }
    static func main() async throws {
        let port = Int(CommandLine.arguments[1])!
        let suite = UUID().uuidString
        let preferences = UserDefaults(suiteName:suite)!
        defer { preferences.removePersistentDomain(forName:suite) }
        let c = Control(port:port, defaults:preferences)
        let client = KEF(host:"127.0.0.1",port:port)
        precondition(Device.address("192.168.1.300") == nil)
        precondition(Device.address("http://localhost/foo") == nil)
        precondition(Device.address(" KEF.local. ") == "kef.local")
        c.connect("127.0.0.1")
        try await settle(c)
        precondition(c.reading == Reading(volume:50,muted:false,source:"usb"))
        precondition(c.device?.family == "LSX II" && c.device?.inputs.count == 6)
        for n in 0..<130 {
            c.adjust(n)
            try await Task.sleep(for:.milliseconds(2))
        }
        try await settle(c)
        precondition(c.reading?.volume == 100)
        c.adjust(-12)
        try await settle(c)
        precondition(c.reading?.volume == 0)
        c.adjust(42)
        c.toggleMute()
        try await settle(c)
        precondition(c.reading?.volume == 42 && c.reading?.muted == true)
        c.toggleMute()
        try await settle(c)
        precondition(c.reading?.muted == false)
        for input in [Input.wifi,.bluetooth,.tv,.analog,.optical,.usb] {
            c.select(input)
            try await settle(c)
            let actual = try await client.snapshot()
            precondition(c.reading == actual && actual.source == input.rawValue && c.message == nil)
        }
        c.adjust(37)
        try await settle(c)
        precondition(c.message != nil && c.reading?.volume == 42)
        try await client.send(.volume(48))
        await c.refresh()
        precondition(c.reading?.volume == 48)
        print("PASS: device, volume coalescing and limits, mute, six inputs, rejected write rollback, external sync")
    }
}
