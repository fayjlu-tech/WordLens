import SwiftUI

/// Shown when user's device is not supported
struct DeviceNotSupportedView: View {
    let reason: String

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "iphone.slash")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)

            Text("Device Not Supported")
                .font(.title.weight(.bold))

            Text(reason)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            VStack(alignment: .leading, spacing: 12) {
                Text("Supported Devices")
                    .font(.headline)
                    .padding(.horizontal, 32)

                SupportedDevicesList()
            }
            .padding(.top, 16)

            Spacer()

            Text("Please use a supported iPhone model")
                .font(.footnote)
                .foregroundStyle(.tertiary)
                .padding(.bottom, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
    }
}

private struct SupportedDevicesList: View {
    let devices = [
        ("iPhone 15 Pro", "iPhone 15 Pro Max"),
        ("iPhone 16 Pro", "iPhone 16 Pro Max"),
        ("iPhone 17", "iPhone Air"),
        ("iPhone 17 Pro", "iPhone 17 Pro Max"),
        ("iPhone 17e", "and later iPhone models"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(devices.enumerated()), id: \.offset) { index, row in
                HStack {
                    Text("✓ \(row.0)")
                        .font(.subheadline)
                    Spacer()
                    Text(row.1)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 32)
                .padding(.vertical, 10)

                if index < devices.count - 1 {
                    Divider()
                        .padding(.leading, 32)
                }
            }
        }
        .padding(.vertical, 8)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 20)
    }
}

#Preview {
    DeviceNotSupportedView(reason: "This device does not have at least 7GB of memory required for the local AI model")
}
