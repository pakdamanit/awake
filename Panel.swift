import SwiftUI
import ServiceManagement

struct Panel: View {
    @ObservedObject var p: Power
    @State var settings = false
    @State var countdown = true
    @State var minutes = 30
    @State var time = Date().addingTimeInterval(3600)
    @State var mode = RepeatMode.once
    @State var lidPrompt = false
    @Environment(\.accessibilityReduceMotion) var reducedMotion
    @State var editing = false
    var header: some View {
        ZStack(alignment:.leading) {
            Landscape(rise:p.holding ? 0 : 1)
                .animation(reducedMotion ? nil : .easeInOut(duration:1.15),value:p.holding)
            VStack(alignment:.leading,spacing:5) {
                HStack {
                    Label("AWAKE",systemImage:p.holding ? "sun.max.fill" : "moon.stars.fill").tracking(1.6)
                    Text("•")
                    Label("\(p.percent)%",systemImage:p.ac ? "battery.100.bolt" : "battery.50")
                }.font(Theme.caption)
                if let d = p.deadline {
                    Text(d,style:.timer).font(.system(size:30,weight:.bold,design:.rounded)).monospacedDigit()
                    Text("Sleep · " + d.formatted(.dateTime.weekday().hour().minute()) + " · " + p.repeatMode.rawValue)
                } else {
                    Text(p.blocked ? "Battery saver" : p.holding ? "Staying awake" : "Normal sleep")
                        .font(.system(size:26,weight:.bold,design:.rounded))
                    Text(p.blocked ? "Awake paused at 20% or less" : p.lid ? "Closed-lid mode active" : p.holding ? "Idle sleep prevented" : "Following macOS settings")
                }
            }.font(.callout).foregroundStyle(.white).padding(.leading,18).padding(.bottom,12)
        }.frame(height:118).clipShape(RoundedRectangle(cornerRadius:18))
    }
    var controls: some View {
        VStack(spacing:4) {
            SwitchRow("cup.and.saucer.fill","Keep awake",p.once ? "Until your sleep timer ends" : "Prevent idle sleep   ⌃⌥⌘ A",.orange,Binding(get:{p.holding},set:{p.awake = $0; p.refresh()})).disabled(p.once || p.blocked || p.lid)
            Divider()
            SwitchRow("sun.max.fill","Keep display on","Prevent automatic dimming",.cyan,$p.display).disabled(!p.holding)
        }
    }
    func target(_ now: Date) -> Date {
        countdown ? now.addingTimeInterval(Double(minutes)*60) : nextDate(time,mode,after:now)
    }

    func preview(_ date: Date) -> String {
        let c = Calendar.current
        let day = c.isDateInToday(date) ? "Today" : c.isDateInTomorrow(date) ? "Tomorrow" : date.formatted(.dateTime.weekday(.wide))
        return day + " at " + date.formatted(date:.omitted,time:.shortened)
    }

    private func adjustTime(_ delta: Int) -> some View {
        Button {
            if let shifted = Calendar.current.date(byAdding:.minute,value:delta,to:time) {
                time = shifted
            }
        } label: {
            Text(delta < 0 ? "−5m" : "+5m")
                .font(Theme.title).monospacedDigit()
                .frame(width:48,height:30)
                .background(Theme.accent.opacity(0.14),in:Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(delta < 0 ? "Five minutes earlier" : "Five minutes later")
    }

    var timeControls: some View {
        VStack(spacing:10) {
            HStack(spacing:14) {
                adjustTime(-5)
                VStack(spacing:2) {
                    Label("Sleep at", systemImage:"moon.stars.fill")
                        .font(Theme.caption).foregroundStyle(.secondary)
                    SleepClock(time:$time).fixedSize()
                }
                adjustTime(5)
            }
            HStack(spacing:5) {
                ForEach(RepeatMode.allCases,id:\.self) { option in
                    Button(option.rawValue) { mode = option }
                        .buttonStyle(Tile(selected:mode == option))
                }
            }
        }
    }

    var scheduler: some View {
        VStack(spacing:10) {
            if let date = p.deadline, !editing {
                HStack {
                    Label(preview(date),systemImage:"calendar.badge.clock").font(Theme.title)
                    Spacer()
                    Text(p.repeatMode.rawValue).font(Theme.caption).foregroundStyle(.secondary)
                }
                HStack {
                    Button {
                        time = date
                        mode = p.repeatMode
                        countdown = false
                        editing = true
                    } label: { Label("Edit",systemImage:"pencil") }
                    Button { p.schedule(nil,.once) } label: { Label("Cancel",systemImage:"xmark.circle") }
                }.buttonStyle(Tile())
            } else {
                HStack {
                    Button { countdown = true } label: { Label("Timer",systemImage:"timer") }.buttonStyle(Tile(selected:countdown))
                    Button { countdown = false } label: { Label("Schedule",systemImage:"calendar") }.buttonStyle(Tile(selected:!countdown))
                }
                if countdown {
                    HStack {
                        Stepper("\(minutes) min",value:$minutes,in:1...1440).monospacedDigit().fixedSize()
                        ForEach([15,30,60,120],id:\.self) { m in
                            Button(m < 60 ? "\(m)m" : "\(m/60)h") { minutes = m }.buttonStyle(Tile(selected:m == minutes))
                        }
                    }
                } else { timeControls }
                TimelineView(.everyMinute) { context in
                    Label("Next sleep · " + preview(target(context.date)),systemImage:"moon.stars")
                        .font(Theme.caption).foregroundStyle(.secondary).monospacedDigit()
                }
                HStack {
                    if editing {
                        Button("Discard") { editing = false }.buttonStyle(Tile())
                    }
                    Button {
                        p.schedule(target(Date()),countdown ? .once : mode)
                        editing = false
                    } label: {
                        Label(editing ? "Save changes" : countdown ? "Sleep in \(minutes) min" : "Schedule sleep",systemImage:editing ? "checkmark" : "moon.zzz.fill")
                    }.buttonStyle(Tile(selected:true))
                }
            }
        }.padding(Theme.gap).background(Theme.ink,in:RoundedRectangle(cornerRadius:Theme.radius))
        .onChange(of:p.deadline) { _,_ in editing = false }
    }
    var preferences: some View {
        VStack(spacing:6) {
            SwitchRow("battery.25","Battery protection","Pause keep-awake at 20%",.green,Binding(get:{p.protect},set:{p.protect = $0; UserDefaults.standard.set($0,forKey:"protect"); p.readPower()}))
            SwitchRow("bolt.fill","While plugged in","Start on AC, stop on battery",.orange,Binding(get:{p.autoAC},set:{p.autoAC = $0; UserDefaults.standard.set($0,forKey:"autoAC"); p.awake = $0 && p.ac; p.refresh()}))
            SwitchRow("laptopcomputer","Closed-lid mode",p.pending ? "Waiting for permission…" : "Requires AC and admin approval",.purple,Binding(get:{p.lid || p.pending},set:{if $0 { lidPrompt = true } else { p.stopLid() }})).disabled(!p.ac && !p.lid)
            SwitchRow("power","Launch at login","Open Awake in the menu bar",.blue,Binding(get:{p.login},set:p.setLogin))
            Divider()
            HStack { Label("Toggle awake",systemImage:"cup.and.saucer"); Spacer(); Text("⌃ ⌥ ⌘ A") }
            HStack { Label("Blackout",systemImage:"display"); Spacer(); Text("⌃ ⌥ ⌘ B") }
            HStack { Label("Open Awake",systemImage:"moon"); Spacer(); Text("⌃ ⌥ ⌘ D") }
        }
    }
    private func confirmSleep() {
        let alert = NSAlert()
        let overriding = p.holding || p.lid || p.pending
        alert.messageText = overriding ? "Sleep is disabled. Sleep anyway?" : "Sleep this Mac?"
        var details: [String] = []
        if p.awake { details.append("Keep Awake will turn off.") }
        if p.lid || p.pending { details.append("Awake will stop closed-lid mode before sleeping.") }
        if p.deadline != nil { details.append("Your scheduled sleep will stay set.") }
        alert.informativeText = details.joined(separator:" ")
        alert.alertStyle = overriding ? .warning : .informational
        let cancel = alert.addButton(withTitle:"Cancel")
        cancel.keyEquivalent = "\r"
        cancel.keyEquivalentModifierMask = []
        alert.addButton(withTitle:overriding ? "Sleep Anyway" : "Sleep Now")
        guard alert.runModal() == .alertSecondButtonReturn else { return }
        p.sleepMac()
    }

    var body: some View {
        VStack(spacing:Theme.gap) {
            header
            if settings { preferences } else {
                controls
                scheduler
                HStack {
                    Button { p.display = false; p.command("displaysleepnow") } label: { Label("Display off",systemImage:"display") }
                    Button { confirmSleep() } label: { Label("Sleep now",systemImage:"moon.fill") }
                }.buttonStyle(Tile())
            }
            if !p.error.isEmpty { Text(p.error).font(.caption).foregroundStyle(.red).fixedSize(horizontal:false,vertical:true) }
            Divider()
            HStack {
                Button { settings.toggle() } label: { Label(settings ? "Back" : "Settings",systemImage:settings ? "chevron.left" : "gearshape.fill") }
                Spacer()
                Label("Blackout",systemImage:"return").foregroundStyle(.secondary)
                Spacer()
                Button { NSApp.terminate(nil) } label: { Label("Quit",systemImage:"power") }
            }.buttonStyle(.plain).font(Theme.caption)
        }.padding(14).frame(width:360).tint(Theme.accent)
        .alert("Keep awake with the lid closed?",isPresented:$lidPrompt) {
            Button("Cancel",role:.cancel) {}
            Button("Enable"){ p.startLid() }
        } message: { Text("Disables system sleep globally until stopped, unplugged or Awake quits. Keep your Mac ventilated. After a power loss, check sleep settings before putting it in a bag.") }
    }
}

/// Keep native hour/minute editing and the user's 12/24-hour preference.
private struct SleepClock: NSViewRepresentable {
    @Binding var time: Date

    func makeCoordinator() -> Coordinator { Coordinator($time) }

    func makeNSView(context: Context) -> NSDatePicker {
        let clock = NSDatePicker()
        clock.datePickerStyle = .textField
        clock.datePickerElements = .hourMinute
        clock.isBordered = false
        clock.isBezeled = false
        clock.drawsBackground = false
        clock.font = NSFont.monospacedDigitSystemFont(ofSize:30,weight:.semibold)
        clock.setAccessibilityLabel("Sleep at")
        clock.target = context.coordinator
        clock.action = #selector(Coordinator.changed(_:))
        clock.dateValue = time
        return clock
    }

    func updateNSView(_ clock: NSDatePicker, context: Context) {
        context.coordinator.time = $time
        if clock.dateValue != time { clock.dateValue = time }
    }

    final class Coordinator: NSObject {
        var time: Binding<Date>
        init(_ time: Binding<Date>) { self.time = time }
        @objc func changed(_ sender: NSDatePicker) { time.wrappedValue = sender.dateValue }
    }
}
