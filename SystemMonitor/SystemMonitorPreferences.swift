import PockKit
import AppKit

@objc(SystemMonitorPreferences)
public class SystemMonitorPreferences: NSViewController, PKWidgetPreference {

    public static var nibName: NSNib.Name = ""

    private let prefs = SystemMonitorPrefs.shared

    public override func loadView() {
        let itemCount = 6
        let rowHeight = 28
        let topPadding = 20
        let titleHeight = 30
        let totalHeight = topPadding + titleHeight + itemCount * rowHeight + 10
        let container = NSFlippedView(frame: NSRect(x: 0, y: 0, width: 280, height: CGFloat(totalHeight)))

        let title = NSTextField(labelWithString: "Show metrics:")
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        title.frame = NSRect(x: 20, y: topPadding, width: 200, height: titleHeight)
        container.addSubview(title)

        let items: [(String, Bool, (Bool) -> Void)] = [
            ("CPU usage",          prefs.showCPU,     { self.prefs.showCPU     = $0 }),
            ("Memory usage",       prefs.showMemory,  { self.prefs.showMemory  = $0 }),
            ("CPU temperature",    prefs.showThermal, { self.prefs.showThermal = $0 }),
            ("Disk free space",    prefs.showDisk,    { self.prefs.showDisk    = $0 }),
            ("Network download",   prefs.showNetDown, { self.prefs.showNetDown = $0 }),
            ("Network upload",     prefs.showNetUp,   { self.prefs.showNetUp   = $0 }),
        ]

        for (i, item) in items.enumerated() {
            let checkbox = NSButton(checkboxWithTitle: item.0, target: nil, action: nil)
            checkbox.state = item.1 ? .on : .off
            checkbox.frame = NSRect(x: 20, y: topPadding + titleHeight + i * rowHeight, width: 240, height: 22)
            checkbox.target = self
            checkbox.tag = i
            checkbox.action = #selector(checkboxToggled(_:))
            container.addSubview(checkbox)
        }

        self.view = container
        self._handlers = items.map { $0.2 }
        self._states   = items.map { $0.1 }
    }

    private var _handlers: [(Bool) -> Void] = []
    private var _states: [Bool] = []

    @objc private func checkboxToggled(_ sender: NSButton) {
        guard sender.tag < _handlers.count else { return }
        _handlers[sender.tag](sender.state == .on)
    }

    public func reset() {

        UserDefaults.standard.removeObject(forKey: "SM.showCPU")
        UserDefaults.standard.removeObject(forKey: "SM.showMemory")
        UserDefaults.standard.removeObject(forKey: "SM.showDisk")
        UserDefaults.standard.removeObject(forKey: "SM.showNetDown")
        UserDefaults.standard.removeObject(forKey: "SM.showNetUp")
        UserDefaults.standard.removeObject(forKey: "SM.showThermal")
        SystemMonitorPrefs.shared.notify()
    }
}

// NSView with flipped coordinate system (Y=0 at top)
private class NSFlippedView: NSView {
    override var isFlipped: Bool { true }
}
