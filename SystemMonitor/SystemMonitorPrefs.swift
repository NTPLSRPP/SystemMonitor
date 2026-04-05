import Foundation

extension NSNotification.Name {
    static let systemMonitorPrefsChanged = NSNotification.Name("systemMonitorPrefsChanged")
}

class SystemMonitorPrefs {
    static let shared = SystemMonitorPrefs()
    private let defaults = UserDefaults.standard

    var showCPU: Bool {
        get { defaults.object(forKey: "SM.showCPU") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "SM.showCPU"); notify() }
    }
    var showMemory: Bool {
        get { defaults.object(forKey: "SM.showMemory") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "SM.showMemory"); notify() }
    }
    var showDisk: Bool {
        get { defaults.object(forKey: "SM.showDisk") as? Bool ?? false }
        set { defaults.set(newValue, forKey: "SM.showDisk"); notify() }
    }
    var showNetDown: Bool {
        get { defaults.object(forKey: "SM.showNetDown") as? Bool ?? false }
        set { defaults.set(newValue, forKey: "SM.showNetDown"); notify() }
    }
    var showNetUp: Bool {
        get { defaults.object(forKey: "SM.showNetUp") as? Bool ?? false }
        set { defaults.set(newValue, forKey: "SM.showNetUp"); notify() }
    }
    var showThermal: Bool {
        get { defaults.object(forKey: "SM.showThermal") as? Bool ?? false }
        set { defaults.set(newValue, forKey: "SM.showThermal"); notify() }
    }

    func notify() {
        NotificationCenter.default.post(name: .systemMonitorPrefsChanged, object: nil)
    }
}
