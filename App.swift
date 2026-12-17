import SwiftUI
import Carbon

@main @MainActor final class Dusk: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    static let shared = Dusk()
    static func main() {
        let app = NSApplication.shared
        app.delegate = shared
        app.run()
    }
    let p = Power()
    let pop = NSPopover()
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    var keys = [EventHotKeyRef]()
    var last = ""
    func applicationDidFinishLaunching(_ notification: Notification) {
        let host = NSHostingController(rootView:Panel(p:p))
        host.sizingOptions = [.preferredContentSize]
        pop.contentViewController = host
        pop.animates = false
        pop.behavior = .transient
        pop.delegate = self
        host.view.layoutSubtreeIfNeeded()
        pop.contentSize = host.view.fittingSize
        item.button?.target = self
        item.button?.action = #selector(toggle)
        item.button?.sendAction(on:.leftMouseDown)
        Blackout.shared.install()
        p.statusChanged = { [weak self] in self?.update() }
        update()
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _,event,_ in
            var id = EventHotKeyID()
            GetEventParameter(event,UInt32(kEventParamDirectObject),UInt32(typeEventHotKeyID),nil,MemoryLayout<EventHotKeyID>.size,nil,&id)
            let key = id.id
            Task { @MainActor in Dusk.shared.performKey(key) }
            return noErr
        },1,&spec,nil,nil)
        for (i,key) in [kVK_ANSI_A,kVK_ANSI_B,kVK_ANSI_D].enumerated() {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature:0x4455534B,id:UInt32(i))
            RegisterEventHotKey(UInt32(key),UInt32(controlKey | optionKey | cmdKey),id,GetApplicationEventTarget(),0,&ref)
            if let ref { keys.append(ref) } else { p.error = "A shortcut is already in use." }
        }
    }
    func performKey(_ key: UInt32) {
        switch key {
        case 0:
            if p.once || p.lid || p.blocked { NSSound.beep(); return }
            p.awake.toggle(); p.refresh()
        case 1: Blackout.shared.toggle()
        default: toggle()
        }
    }
    func update() {
        let icon = p.deadline != nil ? "timer" : p.holding ? "sun.max.fill" : "moon.stars.fill"
        guard icon != last else { return }
        last = icon
        item.button?.image = NSImage(systemSymbolName:icon,accessibilityDescription:"Dusk")
    }
    @objc func toggle() {
        if pop.isShown { pop.performClose(nil); return }
        guard let button = item.button else { return }
        NSApp.activate(ignoringOtherApps:true)
        pop.show(relativeTo:button.bounds,of:button,preferredEdge:.minY)
        pop.contentViewController?.view.window?.makeKey()
        Blackout.shared.panelVisible = true
    }
    func popoverDidClose(_ notification: Notification) { Blackout.shared.panelVisible = false }
    func applicationWillTerminate(_ notification: Notification) { p.stopLid() }
}
