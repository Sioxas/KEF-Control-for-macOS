import SwiftUI

private let copper = Color(red: 1, green: 0.72, blue: 0.51)
private let secondaryInk = Color(white: 0.71)
private let live = Color(red:0.49, green:0.86, blue:0.68)
private let pair = NSImage(contentsOf: Bundle.main.resourceURL!.appendingPathComponent("Pair.png")) ?? NSImage()

private struct Press: ButtonStyle {
    var radius: CGFloat = 10
    @State private var hovering = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(.white.opacity(configuration.isPressed ? 0.14 : (hovering ? 0.065 : 0)),
                        in: RoundedRectangle(cornerRadius:radius))
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed ? 0.965 : 1)
            .onHover { hovering = $0 }
            .animation(.easeOut(duration:0.1),value:configuration.isPressed)
    }
}

private struct IconButton: View {
    let icon: String
    let label: String
    var active = false
    var filled = false
    var size: CGFloat = 15
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size:size,weight:.medium))
                .foregroundStyle(active ? copper : Color(white:0.9))
                .frame(width:30,height:30)
                .background(active ? copper.opacity(0.14) : .white.opacity(filled ? 0.08 : 0),in:Circle())
        }.buttonStyle(Press(radius:15)).accessibilityLabel(label).help(label)
    }
}

private struct InputGlyph: View {
    let item: Input
    var body: some View {
        Group {
            switch item {
            case .wifi: Image(systemName:"wifi")
            case .tv: Image(systemName:"tv")
            case .analog: Image(systemName:"headphones")
            case .coaxial: Image(systemName:"circle.circle")
            case .usb:
                ZStack {
                    Capsule().stroke(lineWidth:1.7).frame(width:21,height:10.5)
                    Capsule().frame(width:11,height:1.9)
                }
            case .optical:
                ZStack {
                    RoundedRectangle(cornerRadius:4).stroke(lineWidth:1.6).frame(width:18,height:18)
                    Image(systemName:"sun.max.fill").font(.system(size:11))
                }
            case .bluetooth:
                Path { p in
                    p.move(to: .init(x:5,y:5))
                    p.addLine(to:.init(x:17,y:16))
                    p.addLine(to:.init(x:11,y:21))
                    p.addLine(to:.init(x:11,y:1))
                    p.addLine(to:.init(x:17,y:6))
                    p.addLine(to:.init(x:5,y:17))
                }.stroke(style:.init(lineWidth:1.8,lineCap:.round,lineJoin:.round))
            }
        }.font(.system(size:18,weight:.medium)).frame(width:22,height:22)
    }
}

private struct VolumeBar: View {
    let level: Int
    let muted: Bool
    let change: (Int) -> Void
    @State private var hover = false
    var body: some View {
        GeometryReader { proxy in
            let span = max(1,proxy.size.width - 16)
            let position = span * CGFloat(level) / 100
            ZStack(alignment:.leading) {
                Capsule().fill(.white.opacity(0.13)).frame(height:6)
                Capsule().fill(LinearGradient(colors:[Color(red:0.82,green:0.45,blue:0.26),copper],
                                             startPoint:.leading,endPoint:.trailing))
                    .frame(width:position+8,height:6).opacity(muted ? 0.35 : 1)
                Circle().fill(Color(white:0.98)).shadow(color:.black.opacity(0.35),radius:3,y:1)
                    .frame(width:16,height:16).scaleEffect(hover ? 1.12 : 1).offset(x:position)
            }
            .frame(maxHeight:.infinity)
            .contentShape(Rectangle())
            .onHover { hover = $0 }
            .gesture(DragGesture(minimumDistance:0).onChanged {
                change(Int((($0.location.x - 8) / span * 100).rounded()))
            })
        }.frame(height:28)
        .accessibilityElement().accessibilityLabel("音量").accessibilityValue("\(level)")
        .accessibilityAdjustableAction { change(level + ($0 == .increment ? 1 : -1)) }
    }
}

struct Panel: View {
    @ObservedObject var control: Control
    @State private var host = ""
    private var state: Reading? { control.reading }
    private var useSettings: Bool { control.settings || state == nil }
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:4) {
                Text("KEF").font(.system(size:16,weight:.bold)).tracking(1.3)
                Text("Control").font(.system(size:15,weight:.medium)).foregroundStyle(secondaryInk)
                Spacer()
                if useSettings && state != nil {
                    Button("完成") { control.settings = false }.buttonStyle(.plain).foregroundStyle(copper)
                        .frame(height:30)
                } else if !useSettings {
                    IconButton(icon:"gearshape",label:"音箱设置") { control.settings = true }
                } else {
                    IconButton(icon:"arrow.clockwise",label:"重新搜索") { control.scan() }
                }
            }.frame(height:30)
            if useSettings {
                connection
            } else if let device = control.device, let state {
                main(device,state)
            }
        }
        .padding(.horizontal,20).padding(.top,14).padding(.bottom,19)
        .frame(width:344,height:426,alignment:.top)
        .background(
            RadialGradient(colors:[Color(red:0.26,green:0.205,blue:0.18),Color(white:0.135),Color(white:0.105)],
                           center:UnitPoint(x:0.8,y:0.18),startRadius:1,endRadius:274)
        )
        .foregroundStyle(.white).preferredColorScheme(.dark).environment(\.colorScheme,.dark)
        .tint(copper)
    }
    private func main(_ device: Device, _ state: Reading) -> some View {
        VStack(spacing:0) {
            HStack(spacing:6) {
                VStack(alignment:.leading,spacing:6) {
                    HStack(spacing:6) {
                        Circle().fill(state.standby ? copper : live).frame(width:6,height:6)
                        Text(control.switching ? "正在切换" : (state.standby ? "待机" : "已连接"))
                            .font(.system(size:11,weight:.medium)).foregroundStyle(secondaryInk)
                    }
                    Text(device.family).font(.system(size:25,weight:.semibold))
                        .lineLimit(1).minimumScaleFactor(0.65)
                    Text(device.name).font(.system(size:12)).foregroundStyle(secondaryInk).lineLimit(1)
                }
                Spacer(minLength:0)
                Image(nsImage:pair).resizable().scaledToFit().frame(width:131)
                    .shadow(color:.black.opacity(0.3),radius:6,y:5)
            }.frame(height:112)
            Divider().opacity(0.6)
            HStack(spacing:8) {
                IconButton(icon:state.muted ? "speaker.slash.fill" : "speaker.wave.2.fill",
                           label:state.muted ? "取消静音" : "静音",active:state.muted) { control.toggleMute() }
                Text("\(state.volume)").font(.system(size:31,weight:.medium,design:.rounded)).monospacedDigit()
                if state.muted { Text("已静音").foregroundStyle(copper).font(.system(size:11)) }
                Spacer()
                IconButton(icon:"minus",label:"降低音量",filled:true,size:13) { control.adjust(state.volume-1) }
                IconButton(icon:"plus",label:"提高音量",filled:true,size:13) { control.adjust(state.volume+1) }
            }.padding(.top,13)
            VolumeBar(level:state.volume,muted:state.muted,change:control.adjust).padding(.top,3)
            HStack {
                Text("音源").font(.system(size:13,weight:.semibold))
                Spacer()
                if let msg = control.message {
                    Text(msg).font(.system(size:11)).foregroundStyle(copper)
                } else if state.standby {
                    Text("选择音源以唤醒").font(.system(size:11)).foregroundStyle(secondaryInk)
                } else if control.switching {
                    ProgressView().controlSize(.small)
                }
            }.frame(height:20).padding(.top,12).padding(.bottom,9)
            let cols = device.inputs.count > 6 ? 4 : (device.inputs.count == 4 ? 2 : 3)
            LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:cols),spacing:8) {
                ForEach(device.inputs,id:\.self) { item in
                    let selected = state.source == item.rawValue
                    Button { control.select(item) } label: {
                        VStack(spacing:5) {
                            InputGlyph(item:item)
                            Text(item.label).font(.system(size:12,weight:.medium)).lineLimit(1).minimumScaleFactor(0.8)
                        }.foregroundStyle(selected ? copper : Color(white:0.89))
                            .frame(maxWidth:.infinity).frame(height:60)
                            .background(selected ? copper.opacity(0.13) : .white.opacity(0.06),
                                        in: RoundedRectangle(cornerRadius:11))
                            .overlay(RoundedRectangle(cornerRadius:11)
                                .strokeBorder(selected ? copper.opacity(0.69) : .white.opacity(0.065),lineWidth:1))
                    }.buttonStyle(Press(radius:11))
                        .accessibilityLabel(item.label).accessibilityAddTraits(selected ? .isSelected : [])
                        .disabled(control.switching)
                }
            }
        }
    }
    private var connection: some View {
        VStack(alignment:.leading,spacing:12) {
            HStack {
                Text("选择音箱").font(.system(size:20,weight:.semibold))
                Spacer()
                if control.searching || control.connecting { ProgressView().controlSize(.small) }
                if state != nil { IconButton(icon:"arrow.clockwise",label:"重新搜索") { control.scan() } }
            }.frame(height:30)
            Group {
                if control.devices.isEmpty {
                    VStack(spacing:8) {
                        Image(systemName:"hifispeaker.2").font(.system(size:28)).foregroundStyle(copper)
                        Text(control.connecting ? "正在连接音箱…" : (control.searching ? "正在搜索附近的 KEF 音箱…" : "未发现音箱"))
                        Text("请允许本地网络访问，并确保 Mac 和音箱\n连接到同一个局域网。")
                            .multilineTextAlignment(.center).font(.system(size:12)).foregroundStyle(secondaryInk)
                    }.frame(maxWidth:.infinity,maxHeight:.infinity)
                } else {
                    ScrollView {
                        ForEach(control.devices) { item in
                            Button { control.connect(item.host) } label: {
                                HStack(spacing:12) {
                                    Image(systemName:"hifispeaker.2").font(.system(size:20)).foregroundStyle(copper)
                                    VStack(alignment:.leading,spacing:3) {
                                        Text(item.name).fontWeight(.medium).lineLimit(1)
                                        Text(item.host).font(.system(size:11)).foregroundStyle(secondaryInk)
                                    }
                                    Spacer()
                                    if control.device?.host == item.host && state != nil {
                                        Image(systemName:"checkmark").foregroundStyle(copper)
                                    }
                                }.padding(12).background(.white.opacity(0.06),in:RoundedRectangle(cornerRadius:10))
                            }.buttonStyle(Press()).disabled(control.busy || control.connecting)
                        }
                    }
                }
            }.frame(height:126)
            Text("手动连接").fontWeight(.medium)
            HStack {
                TextField("音箱 IP 地址或 .local 主机名",text:$host)
                    .textFieldStyle(.plain).onSubmit { control.connect(host) }
                    .padding(9).background(.white.opacity(0.07),in:RoundedRectangle(cornerRadius:8))
                Button { control.connect(host) } label: {
                    Text("连接").fontWeight(.medium).foregroundStyle(Color(white:0.1))
                        .frame(width:58,height:34).background(copper,in:RoundedRectangle(cornerRadius:8))
                }.buttonStyle(Press()).disabled(control.busy || control.connecting)
            }
            Text(control.message ?? "").font(.system(size:12)).foregroundStyle(copper).lineLimit(2)
            Spacer(minLength:0)
            Divider()
            HStack {
                Button("退出 KEF Control") { NSApp.terminate(nil) }.buttonStyle(.plain)
                Spacer()
                Text("v1.0").font(.system(size:11))
            }.foregroundStyle(secondaryInk)
        }.padding(.top,15)
    }
}
