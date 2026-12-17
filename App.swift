import SwiftUI
import Carbon

@main @MainActor final class Awake: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    static let shared = Awake()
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
            Task { @MainActor in Awake.shared.performKey(key) }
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
        let icon = p.deadline != nil ? "Sleep scheduled" : p.holding ? "Staying awake" : "Normal sleep"
        guard icon != last else { return }
        last = icon
        let awake = p.holding
        let scheduled = p.deadline != nil
        let image = NSImage(size:NSSize(width:20,height:18),flipped:false) { _ in
            NSColor.black.setFill()
            NSColor.black.setStroke()
            func stroke(_ points: [NSPoint]) {
                let path = NSBezierPath()
                path.move(to:points[0])
                for point in points.dropFirst() { path.line(to:point) }
                path.lineWidth = 1.65
                path.lineCapStyle = .round
                path.lineJoinStyle = .round
                path.stroke()
            }
            stroke([.init(x:1.5,y:4),.init(x:18.5,y:4)])
            stroke([.init(x:6,y:1.5),.init(x:14,y:1.5)])
            if scheduled {
                let dial = NSBezierPath(ovalIn:NSRect(x:5,y:6.5,width:10,height:10))
                dial.lineWidth = 1.5
                dial.stroke()
                stroke([.init(x:10,y:14),.init(x:10,y:11.5),.init(x:12,y:10.5)])
            } else {
                let sun = NSBezierPath()
                sun.appendArc(withCenter:.init(x:10,y:6.5),radius:5,startAngle:0,endAngle:180)
                sun.close()
                if awake {
                    sun.fill()
                    for i in 0...4 {
                        let angle = CGFloat(i) * .pi / 4
                        stroke([7.5,9.0].map { r in NSPoint(x:10+r*cos(angle),y:6.5+r*sin(angle)) })
                    }
                } else {
                    sun.lineWidth = 1.6
                    sun.stroke()
                }
            }
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = icon
        item.button?.image = image
        item.button?.toolTip = "Awake · " + icon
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
