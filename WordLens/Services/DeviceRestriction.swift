import Foundation
import Metal

/// Runtime requirements for the local Qwen3-VL model.
enum DeviceRestriction {

    // MARK: - Device Identification

    static let supportedDevicesSummary =
        "iPhone 15 Pro, iPhone 15 Pro Max, iPhone 16 Pro, iPhone 16 Pro Max, and all iPhone 17 models"

    private static let supportedModelIdentifiers: Set<String> = [
        "iPhone16,1", "iPhone16,2",
        "iPhone17,1", "iPhone17,2",
        "iPhone18,1", "iPhone18,2", "iPhone18,3", "iPhone18,4", "iPhone18,5"
    ]

    // MARK: - Compatibility Check

    /// Check if current device meets minimum requirements
    static var isSupported: Bool {
#if targetEnvironment(simulator)
        return true
#else
        guard isSupportedModel else { return false }

        // Must be arm64 (all modern devices are)
        guard isArm64 else { return false }

        // Must have Metal support (all A14+ devices have)
        guard hasMetalSupport else { return false }

        // The model and projector need memory headroom together. Do not allow
        // a hard-coded model list to bypass this requirement.
        return DeviceCapability.supportsLocalModel
#endif
    }

    /// Check the concrete iPhone family before allowing a large model download.
    private static var isSupportedModel: Bool {
        let identifier = currentModelIdentifier
        if supportedModelIdentifiers.contains(identifier) { return true }

        // Future iPhone generations remain eligible when they meet the memory
        // requirement. This excludes all iPads and older iPhone generations.
        guard identifier.hasPrefix("iPhone"),
              let comma = identifier.firstIndex(of: ","),
              let family = Int(identifier[..<comma].dropFirst("iPhone".count)) else {
            return false
        }
        return family >= 19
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
            "iPhone17,1": "iPhone 16 Pro",
            "iPhone17,2": "iPhone 16 Pro Max",
            "iPhone17,3": "iPhone 16",
            "iPhone17,4": "iPhone 16 Plus",
            // iPhone 17
            "iPhone18,1": "iPhone 17 Pro",
            "iPhone18,2": "iPhone 17 Pro Max",
            "iPhone18,3": "iPhone 17",
            "iPhone18,4": "iPhone Air",
            "iPhone18,5": "iPhone 17e",
            // iPhone 16e
            "iPhone17,5": "iPhone 16e",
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
#if targetEnvironment(simulator)
        return nil
#else
        if !isSupportedModel {
            return "This device is not supported."
        }
        if !hasMetalSupport {
            return "This device does not support the Metal graphics required by the local AI model."
        }
        if DeviceCapability.physicalMemoryGB < 7.0 {
            return "此设备内存不足 7GB，无法运行本地 AI 模型（当前: \(String(format: "%.1f", DeviceCapability.physicalMemoryGB))GB）"
        }
        return "This device cannot run the local AI model reliably."
#endif
    }
}
