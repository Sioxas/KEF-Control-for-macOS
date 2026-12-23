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
        let expected = CommandLine.arguments[2]
        precondition(c.language == .system)
        precondition(c.language.text("Source") == (expected == "en" ? "Source" : "音源"))
        let reason = Bundle.main.object(forInfoDictionaryKey:"NSLocalNetworkUsageDescription") as? String
        precondition(reason?.hasPrefix(expected == "en" ? "Find" : "发现") == true)
        let english = Language.english
        let chinese = Language.chinese
        func translations(_ lang: Language) throws -> [String:String] {
            let url = lang.bundle.url(forResource:"Localizable", withExtension:"strings")!
            let data = try Data(contentsOf:url)
            return try PropertyListSerialization.propertyList(from:data,format:nil) as! [String:String]
        }
        let en = try translations(english)
        let zh = try translations(chinese)
        precondition(en.keys == zh.keys && !en.isEmpty)
        for key in en.keys {
            precondition(english.text(key) == key && chinese.text(key) != key && !chinese.text(key).isEmpty)
        }
        c.connect("bad host")
        c.language = .chinese
        precondition(c.message?.contains("请输入") == true)
        c.language = .english
        precondition(c.message?.hasPrefix("Enter an IPv4") == true)
        precondition(Control(defaults:preferences).language == .english)
        c.language = .system
        precondition(Control(defaults:preferences).language == .system)
        precondition(Input.optical.rawValue == "optical" && chinese.text(Input.optical.labelKey) == "光纤")
        print("PASS: \(expected) system language, \(en.count) translations, permissions, switching and persistence")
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
        try await client.send(.volume(50))
        print("PASS: device, volume coalescing and limits, mute, six inputs, rejected write rollback, external sync")
    }
}
