import SwiftUI

struct ModelSetupViewEN: View {
    @ObservedObject private var modelStore = ModelStore.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(systemName: "cpu")
                    .font(.system(size: 46, weight: .medium))
                    .foregroundStyle(.teal)

                Text("Setup Local AI")
                    .font(.title2.weight(.semibold))

                Text("First-time setup requires downloading the Qwen3-VL-2B model and vision component. After download, photos are recognized offline on your device.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 22)

                Text("Model size: \(ModelStore.totalSizeDescription)")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)

                if !DeviceCapability.supportsLocalModel {
                    Label("This device may not have enough memory to run the local model stably", systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                } else if modelStore.isDownloading, let progress = modelStore.downloadProgress {
                    VStack(spacing: 8) {
                        ProgressView(value: progress)
                        Text(modelStore.downloadStage == 1 ? "Downloading language model" : "Downloading vision component")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Button("Cancel Download", role: .cancel) {
                            modelStore.cancelDownload()
                        }
                        .buttonStyle(.bordered)
                    }
                } else if modelStore.isInstalled {
                    Label("Model ready", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else {
                    Button {
                        modelStore.download()
                    } label: {
                        Label("Download Local Model", systemImage: "arrow.down.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.teal)
                    .disabled(!DeviceCapability.supportsLocalModel)

                    Link("View on ModelScope", destination: ModelStore.modelScopePageURL)
                        .font(.footnote)
                }

                if let error = modelStore.downloadError {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    if modelStore.retryCount >= 3 {
                        Button {
                            modelStore.retryCount = 0
                            modelStore.retryDownload()
                        } label: {
                            Label("Retry Download", systemImage: "arrow.clockwise")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                    }
                }

                Spacer()
            }
            .padding(.top, 38)
            .padding(.horizontal, 24)
            .navigationTitle("Local Model")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onChange(of: modelStore.isInstalled) { _, installed in
                if installed { dismiss() }
            }
        }
    }
}
