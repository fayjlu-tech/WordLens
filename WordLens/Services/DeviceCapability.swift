import Foundation

enum DeviceCapability {
    static var physicalMemoryGB: Double {
        Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824
    }

    // The Qwen3-VL-2B weights, vision projector, KV cache and app need headroom together.
    static var supportsLocalModel: Bool {
        physicalMemoryGB >= 7.0
    }
}
