import SwiftUI
import IOKit.ps
import ServiceManagement
import IOKit.pwr_mgt

enum RepeatMode: String, CaseIterable {
    case once = "Once", daily = "Daily", weekdays = "Weekdays"
}

func nextDate(_ time: Date, _ mode: RepeatMode, after now: Date) -> Date {
    let c = Calendar.current
    let parts = c.dateComponents([.hour,.minute], from: time)
    var d = c.nextDate(after: now, matching: parts, matchingPolicy: .nextTime)!
    while mode == .weekdays && c.isDateInWeekend(d) {
        d = c.nextDate(after: d, matching: parts, matchingPolicy: .nextTime)!
    }
    return d
}

@MainActor final class Power: ObservableObject {
    var now = Date()
    @Published var awake = false
    @Published var display = false { didSet { refresh() } }
    @Published var deadline: Date?
    @Published var repeatMode = RepeatMode.once
    @Published var error = ""
    private var systemID: IOPMAssertionID = 0
    private var screenID: IOPMAssertionID = 0
    private let defaults = UserDefaults.standard
    private var timer: Timer?
    private var lastRead = Date()

    @Published var ac = false
    @Published var percent = 100
    @Published var autoAC = UserDefaults.standard.bool(forKey:"autoAC")
    @Published var protect = UserDefaults.standard.object(forKey:"protect") as? Bool ?? true
    @Published var login = SMAppService.mainApp.status == .enabled
    @Published var lid = false
    @Published var pending = false
    var token: Pipe?
    var afterLid = false
    var statusChanged: (() -> Void)?
    var blocked: Bool { protect && !ac && percent <= 20 }
    var once: Bool { deadline != nil && repeatMode == .once }
    var holding: Bool { !blocked && (awake || once || lid) }

    func readPower(initial: Bool = false) {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return }
        for item in list {
            guard let d = IOPSGetPowerSourceDescription(info,item)?.takeUnretainedValue() as? [String:Any],
                  d["Type"] as? String == "InternalBattery",
                  let pct = d["Current Capacity"] as? Int else { continue }
            let plugged = d["Power Source State"] as? String == "AC Power"
            let changed = ac != plugged
            if changed { ac = plugged }
            if pct != percent { percent = pct }
            if autoAC && (initial || changed) { awake = plugged }
            if !ac && (lid || pending) { stopLid() }
            if blocked && awake { awake = false }
            refresh()
            break
        }
    }

    func setLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            login = SMAppService.mainApp.status == .enabled
            if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch { self.error = error.localizedDescription }
    }

    init() {
        awake = CommandLine.arguments.contains("--resume-awake")
        display = CommandLine.arguments.contains("--resume-display")
        repeatMode = RepeatMode(rawValue: defaults.string(forKey:"repeat") ?? "") ?? .once
        deadline = defaults.object(forKey:"deadline") as? Date
        readPower(initial:true)
        if CommandLine.arguments.contains("--resume-idle") { awake = false }
        if let d = deadline, d <= now { advance(d) }
        refresh()
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func assertion(_ kind: String, _ enabled: Bool, _ id: inout IOPMAssertionID) {
        if enabled && id == 0 {
            if IOPMAssertionCreateWithName(kind as CFString, 255, "Awake session" as CFString, &id) != kIOReturnSuccess {
                error = "Couldn’t prevent sleep."
            }
        } else if !enabled && id != 0 {
            IOPMAssertionRelease(id)
            id = 0
        }
    }

    func refresh() {
        let hold = holding
        statusChanged?()
        assertion("PreventUserIdleSystemSleep", hold, &systemID)
        assertion("PreventUserIdleDisplaySleep", hold && display, &screenID)
    }

    func schedule(_ date: Date?, _ mode: RepeatMode) {
        error = ""
        deadline = date
        repeatMode = mode
        defaults.set(date, forKey:"deadline")
        defaults.set(mode.rawValue, forKey:"repeat")
        refresh()
    }

    func advance(_ date: Date) {
        schedule(repeatMode == .once ? nil : nextDate(date, repeatMode, after: now), repeatMode)
    }

    func tick() {
        now = Date()
        if now.timeIntervalSince(lastRead) >= 4 { lastRead = now; readPower() }
        guard let d = deadline, d <= now else { return }
        advance(d)
        if now.timeIntervalSince(d) < 60 { sleepMac() }
        else { error = "Missed sleep time. Skipped for safety." }
    }

    func sleepMac() {
        awake = false
        refresh()
        if lid || pending { afterLid = true; stopLid() } else { command("sleepnow") }
    }

    func command(_ action: String) {
        error = ""
        let p = Process()
        p.executableURL = URL(fileURLWithPath:"/usr/bin/pmset")
        p.arguments = [action]
        p.terminationHandler = { process in
            if process.terminationStatus != 0 {
                Task { @MainActor in self.error = "macOS declined the sleep request." }
            }
        }
        do { try p.run() } catch { self.error = error.localizedDescription }
    }
}

final class BlackWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

@MainActor final class Blackout: NSObject {
    static let shared = Blackout()
    private var windows: [BlackWindow] = []
    private var monitor: Any?
    var panelVisible = false

    func install() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, NSApp.modalWindow == nil, self.panelVisible || !self.windows.isEmpty,
                  [36,76].contains(event.keyCode),
                  event.modifierFlags.intersection([.command,.control,.option,.shift]).isEmpty,
                  !(event.window is NSPanel && event.window?.sheetParent != nil),
                  !(event.window?.firstResponder is NSTextView && self.windows.isEmpty)
            else { return event }
            if !event.isARepeat {
                if self.windows.isEmpty { self.show() } else { self.hide() }
            }
            return nil
        }
        NotificationCenter.default.addObserver(self, selector: #selector(hide),
            name: NSApplication.didResignActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(hide),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    func toggle() { if windows.isEmpty { show() } else { hide() } }

    private func show() {
        NSApp.activate(ignoringOtherApps: true)
        for screen in NSScreen.screens {
            let w = BlackWindow(contentRect: screen.frame, styleMask: .borderless,
                                backing: .buffered, defer: false)
            w.backgroundColor = .black
            w.isOpaque = true
            w.hasShadow = false
            w.level = .screenSaver
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            w.setFrame(screen.frame, display: true)
            windows.append(w)
            w.orderFrontRegardless()
        }
        windows.first?.makeKeyAndOrderFront(nil)
        if !windows.isEmpty { NSCursor.hide() }
    }

    @objc private func hide() {
        guard !windows.isEmpty else { return }
        NSCursor.unhide()
        let old = windows
        windows = []
        old.forEach { $0.orderOut(nil) }
    }
}
