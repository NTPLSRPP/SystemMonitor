import IOKit
import Foundation

// MARK: - SMC Constants

private let kKernelIndexSMC: UInt32 = 2
private let kSMCCmdReadBytes:   UInt8 = 5
private let kSMCCmdReadKeyInfo: UInt8 = 9

// MARK: - SMC Structs

private struct SMCVersion {
    var major: UInt8 = 0; var minor: UInt8 = 0
    var build: UInt8 = 0; var reserved: UInt8 = 0; var release: UInt16 = 0
}
private struct SMCPLimitData {
    var version: UInt16 = 0; var length: UInt16 = 0
    var cpuPLimit: UInt32 = 0; var gpuPLimit: UInt32 = 0; var memPLimit: UInt32 = 0
}
private struct SMCKeyInfoData {
    var dataSize: UInt32 = 0; var dataType: UInt32 = 0; var dataAttributes: UInt8 = 0
}
private struct SMCParamStruct {
    var key: UInt32 = 0
    var vers: SMCVersion = SMCVersion()
    var pLimitData: SMCPLimitData = SMCPLimitData()
    var keyInfo: SMCKeyInfoData = SMCKeyInfoData()
    var padding: UInt16 = 0
    var result: UInt8 = 0; var status: UInt8 = 0
    var data8: UInt8 = 0; var data32: UInt32 = 0
    var bytes: (UInt8,UInt8,UInt8,UInt8,UInt8,UInt8,UInt8,UInt8,
                UInt8,UInt8,UInt8,UInt8,UInt8,UInt8,UInt8,UInt8,
                UInt8,UInt8,UInt8,UInt8,UInt8,UInt8,UInt8,UInt8,
                UInt8,UInt8,UInt8,UInt8,UInt8,UInt8,UInt8,UInt8) =
               (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
}

// MARK: - Reader

final class SMCReader {

    private static var conn: io_connect_t = IO_OBJECT_NULL

    static func open() {
        guard conn == IO_OBJECT_NULL else { return }
        let service = IOServiceGetMatchingService(kIOMasterPortDefault,
                                                  IOServiceMatching("AppleSMC"))
        guard service != IO_OBJECT_NULL else { return }
        IOServiceOpen(service, mach_task_self_, 0, &conn)
        IOObjectRelease(service)
    }

    /// Returns CPU temperature in °C, or nil if unreadable.
    static func cpuTemperature() -> Double? {
        open()
        // Intel keys first, then Apple Silicon
        let candidates = ["TC0P", "TC0D", "TC0E", "TCXC", "Tp09", "Tp0T", "Tp01", "Tp05"]
        for key in candidates {
            if let t = readTemp(key), t > 20 && t < 120 { return t }
        }
        return nil
    }

    // MARK: - Private

    private static func readTemp(_ key: String) -> Double? {
        // Step 1: get key info
        var input  = SMCParamStruct()
        var output = SMCParamStruct()
        input.key   = fourCC(key)
        input.data8 = kSMCCmdReadKeyInfo
        guard call(&input, output: &output) == kIOReturnSuccess else { return nil }

        let dataSize = output.keyInfo.dataSize
        let dataType = output.keyInfo.dataType

        // Step 2: read bytes
        input = SMCParamStruct()
        input.key               = fourCC(key)
        input.keyInfo.dataSize  = dataSize
        input.data8             = kSMCCmdReadBytes
        guard call(&input, output: &output) == kIOReturnSuccess else { return nil }

        // sp78: signed 8.8 fixed-point (Intel)
        if dataType == fourCC("sp78") {
            return Double(output.bytes.0) + Double(output.bytes.1) / 256.0
        }
        // flt : IEEE 754 float (Apple Silicon)
        if dataType == fourCC("flt ") {
            var val: Float = 0
            withUnsafeMutableBytes(of: &val) { ptr in
                ptr[0] = output.bytes.0; ptr[1] = output.bytes.1
                ptr[2] = output.bytes.2; ptr[3] = output.bytes.3
            }
            return Double(val)
        }
        return nil
    }

    private static func call(_ input: inout SMCParamStruct,
                              output: inout SMCParamStruct) -> kern_return_t {
        guard conn != IO_OBJECT_NULL else { return kern_return_t(kIOReturnNotOpen) }
        var inSize  = MemoryLayout<SMCParamStruct>.size
        var outSize = MemoryLayout<SMCParamStruct>.size
        return IOConnectCallStructMethod(conn, kKernelIndexSMC,
                                         &input,  inSize,
                                         &output, &outSize)
    }

    private static func fourCC(_ key: String) -> UInt32 {
        key.prefix(4).unicodeScalars.reduce(0) { ($0 << 8) | UInt32($1.value) }
    }
}
