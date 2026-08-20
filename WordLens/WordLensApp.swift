import SwiftUI
import UIKit

@main
struct WordLensApp: App {
    @UIApplicationDelegateAdaptor(WordLensAppDelegate.self)
    private var appDelegate
    @StateObject private var wordBook = WordBookStore()
    @State private var isDeviceSupported = DeviceRestriction.isSupported

    var body: some Scene {
        WindowGroup {
            if isDeviceSupported {
                ContentViewEN()
                    .environmentObject(wordBook)
                    .onReceive(NotificationCenter.default.publisher(
                        for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
                            Task { await LlamaRuntime.shared.unload() }
                        }
            } else {
                DeviceNotSupportedView(reason: DeviceRestriction.unsupportedReason ?? "This device is not supported")
            }
        }
    }
}

final class WordLensAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        handleEventsForBackgroundURLSession identifier: String,
        completionHandler: @escaping () -> Void
    ) {
        guard identifier == ModelStore.backgroundSessionIdentifier else {
            completionHandler()
            return
        }

        Task { @MainActor in
            ModelStore.shared.setBackgroundEventsCompletion(completionHandler)
        }
    }
}
