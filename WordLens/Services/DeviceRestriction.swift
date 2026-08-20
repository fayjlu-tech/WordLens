import Foundation
import Metal

/// Runtime requirements for the local Qwen3-VL model.
enum DeviceRestriction {

    /// Minimum supported device generation
    enum MinimumGeneration: Int, CaseIterable {
        case iphone15Pro = 15
        case iphone16Pro = 16
        case iphone17 = 17

        var description: String {
            switch self {
            case .iphone15Pro: return "iPhone 15 Pro"
            case .iphone16Pro: return "iPhone 16 Pro"
            case .iphone17: return "iPhone 17"
            }
        }

        var displayName: String {
            switch self {
            case .iphone15Pro: return "iPhone 15 Pro 或更新机型"
            case .iphone16Pro: return "iPhone 16 Pro 或更新机型"
            case .iphone17: return "iPhone 17 或更新机型"
            }
        }
    }

    // MARK: - Device Identification

    /// Used only for the compatibility screen copy. Actual eligibility is
    /// based on capabilities so new devices do not need a model identifier update.
    static let minimumGeneration = MinimumGeneration.iphone15Pro

    // MARK: - Compatibility Check

    /// Check if current device meets minimum requirements
    static var isSupported: Bool {
        // Must be arm64 (all modern devices are)
        guard isArm64 else { return false }

        // Must have Metal support (all A14+ devices have)
        guard hasMetalSupport else { return false }

        // The model and projector need memory headroom together. Do not allow
        // a hard-coded model list to bypass this requirement.
        return DeviceCapability.supportsLocalModel
    }

    /// Check if device is arm64 architecture
    private static var isArm64: Bool {
        #if targetEnvironment(simulator)
        return true // Simulator is always supported for development
        #else
        return true // All iOS devices since iPhone 5s are arm64
        #endif
    }

    /// Check if device supports Metal (required for GPU inference)
    private static var hasMetalSupport: Bool {
        #if targetEnvironment(simulator)
        return true // Simulator has Metal support
        #else
        return MTLCreateSystemDefaultDevice() != nil
        #endif
    }

    /// Get current device model identifier (e.g., "iPhone17,2")
    static var currentModelIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let machineMirror = Mirror(reflecting: systemInfo.machine)
        let identifier = machineMirror.children.reduce("") { identifier, element in
            guard let value = element.value as? Int8, value != 0 else { return identifier }
            return identifier + String(UnicodeScalar(UInt8(value)))
        }
        return identifier
    }

    /// Get device model name for display
    static var currentDeviceModelName: String {
        let identifier = currentModelIdentifier
        return modelName(for: identifier) ?? "未知设备"
    }

    /// Convert model identifier to human-readable name
    static func modelName(for identifier: String) -> String? {
        let names: [String: String] = [
            // iPhone 15
            "iPhone15,4": "iPhone 15",
            "iPhone15,5": "iPhone 15 Plus",
            "iPhone16,1": "iPhone 15 Pro",
            "iPhone16,2": "iPhone 15 Pro Max",
            // iPhone 16
            "iPhone17,1": "iPhone 16",
            "iPhone17,2": "iPhone 16 Pro",
            "iPhone17,3": "iPhone 16 Plus",
            "iPhone17,4": "iPhone 16 Pro Max",
            // iPhone 17
            "iPhone18,1": "iPhone 17 Air",
            "iPhone18,2": "iPhone 17",
            "iPhone18,3": "iPhone 17 Pro",
            "iPhone18,4": "iPhone 17 Pro Max",
            // SE
            "iPhone17,5": "iPhone SE 4",
            // Future
            "iPhone19,1": "iPhone 18 (推测)",
            "iPhone19,2": "iPhone 18 Pro (推测)",
            "iPhone19,3": "iPhone 18 Plus (推测)",
            "iPhone19,4": "iPhone 18 Pro Max (推测)",
        ]
        return names[identifier]
    }

    /// Why this device is not supported (for error message)
    static var unsupportedReason: String? {
        if !hasMetalSupport {
            return "此设备不支持 Metal 图形处理，无法运行本地 AI 模型"
        }
        if DeviceCapability.physicalMemoryGB < 7.0 {
            return "此设备内存不足 7GB，无法运行本地 AI 模型（当前: \(String(format: "%.1f", DeviceCapability.physicalMemoryGB))GB）"
        }
        let deviceName = currentDeviceModelName
        return "「拍图学词」需要 \(minimumGeneration.displayName)，当前设备为 \(deviceName)"
    }
}
