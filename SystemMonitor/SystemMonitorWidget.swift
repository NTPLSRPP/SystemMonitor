import PockKit
import AppKit
import Darwin

// MARK: - Metric

struct Metric {
    let label: String
    let value: String
    let ratio: Double
}

// MARK: - Widget

@objc(SystemMonitorWidget)
public class SystemMonitorWidget: NSObject, PKWidget {

    public static var identifier: String = "com.ntplsrpp.pock.SystemMonitor"
    public var customizationLabel: String = "System Monitor"
    public var view: NSView!

    private var monitorView: SystemMonitorView!
    private var timer: Timer?

    // CPU state
    private var prevCPUTicks: (idle: UInt32, total: UInt32) = (0, 0)

    // Network state
    private var prevNetBytes: (sent: UInt64, received: UInt64) = (0, 0)
    private var prevNetTime: Date = Date()

    required public override init() {
        super.init()
        monitorView = SystemMonitorView()
        view = monitorView
        update()
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.update()
        }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(prefsChanged),
            name: .systemMonitorPrefsChanged,
            object: nil
        )
    }

    @objc private func prefsChanged() {
        update()
    }

    public func viewDidAppear() { update() }
    public func viewWillDisappear() { timer?.invalidate(); timer = nil }

    // MARK: - Update

    private func update() {
        var metrics: [Metric] = []
        let prefs = SystemMonitorPrefs.shared

        if prefs.showCPU {
            let cpu = cpuUsage()
            metrics.append(Metric(label: "CPU", value: "\(Int(cpu * 100))%", ratio: cpu))
        }
        if prefs.showMemory {
            let (used, total) = ramUsage()
            let gb = used / 1_073_741_824
            metrics.append(Metric(label: "MEM", value: String(format: "%.1fG", gb), ratio: used / total))
        }
        if prefs.showDisk {
            let (used, total) = diskUsage()
            let freeGB = (total - used) / 1_073_741_824
            metrics.append(Metric(label: "DSK", value: String(format: "%.0fG", freeGB), ratio: used / total))
        }
        if prefs.showThermal {
            if let temp = SMCReader.cpuTemperature() {
                let ratio = min((temp - 30) / 70.0, 1.0) // 30°C=0%, 100°C=100%
                metrics.append(Metric(label: "TMP", value: String(format: "%.0f°", temp), ratio: ratio))
            } else {
                metrics.append(Metric(label: "TMP", value: "N/A", ratio: 0))
            }
        }
        if prefs.showNetDown || prefs.showNetUp {
            let (sent, received) = getNetworkBytes()
            let now = Date()
            let elapsed = now.timeIntervalSince(prevNetTime)
            if elapsed > 0 && (prevNetBytes.sent > 0 || prevNetBytes.received > 0) {
                if prefs.showNetDown {
                    let downBps = Double(received - prevNetBytes.received) / elapsed
                    metrics.append(Metric(label: "DL", value: formatSpeed(downBps), ratio: min(downBps / 10_000_000, 1.0)))
                }
                if prefs.showNetUp {
                    let upBps = Double(sent - prevNetBytes.sent) / elapsed
                    metrics.append(Metric(label: "UP", value: formatSpeed(upBps), ratio: min(upBps / 10_000_000, 1.0)))
                }
            }
            prevNetBytes = (sent, received)
            prevNetTime = now
        }

        DispatchQueue.main.async { [weak self] in
            self?.monitorView.update(metrics: metrics)
        }
    }

    // MARK: - CPU

    private func cpuUsage() -> Double {
        var load = host_cpu_load_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &load) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        let idle = load.cpu_ticks.2
        let user = load.cpu_ticks.0
        let sys  = load.cpu_ticks.1
        let nice = load.cpu_ticks.3
        let totalNow = user + sys + nice + idle
        let totalDiff = Double(totalNow - prevCPUTicks.total)
        let idleDiff  = Double(idle - prevCPUTicks.idle)
        prevCPUTicks = (idle, totalNow)
        guard totalDiff > 0 else { return 0 }
        return max(0, min(1, (totalDiff - idleDiff) / totalDiff))
    }

    // MARK: - RAM

    private func ramUsage() -> (used: Double, total: Double) {
        let total = Double(ProcessInfo.processInfo.physicalMemory)
        var stats = vm_statistics64_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return (0, total) }
        let used = Double(stats.active_count + stats.wire_count) * Double(vm_kernel_page_size)
        return (used, total)
    }

    // MARK: - Disk

    private func diskUsage() -> (used: Double, total: Double) {
        guard let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
              let total = attrs[.systemSize] as? Double,
              let free  = attrs[.systemFreeSize] as? Double else { return (0, 1) }
        return (total - free, total)
    }

    // MARK: - Network

    private func getNetworkBytes() -> (sent: UInt64, received: UInt64) {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0 else { return (0, 0) }
        defer { freeifaddrs(ifaddr) }
        var sent: UInt64 = 0
        var received: UInt64 = 0
        var ptr = ifaddr
        while let current = ptr {
            let addr = current.pointee
            if addr.ifa_addr.pointee.sa_family == UInt8(AF_LINK) {
                if let data = addr.ifa_data {
                    let net = data.assumingMemoryBound(to: if_data.self).pointee
                    sent     += UInt64(net.ifi_obytes)
                    received += UInt64(net.ifi_ibytes)
                }
            }
            ptr = addr.ifa_next
        }
        return (sent, received)
    }

    private func formatSpeed(_ bps: Double) -> String {
        if bps < 1024 { return "0K" }
        if bps < 1_048_576 { return String(format: "%.0fK", bps / 1024) }
        return String(format: "%.1fM", bps / 1_048_576)
    }
}
