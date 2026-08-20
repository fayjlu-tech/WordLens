import SwiftUI

/// Displays the captured image with a highlighted bounding box around the detected object
struct ObjectHighlightView: View {
    let image: UIImage
    let boundingBox: [Double]?
    let word: DetectedWord?

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                // Background image
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: geometry.size.width)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                // Bounding box overlay
                if let box = boundingBox, box.count >= 4, let word {
                    let result = normalizedBoxToFrame(box, imageSize: image.size, fitting: geometry.size)
                    if result.isValid {
                        // Highlight rectangle with animation
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.teal, lineWidth: 3)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.teal.opacity(0.15))
                            )
                            .frame(width: result.rect.width, height: result.rect.height)
                            .position(x: result.rect.midX, y: result.rect.midY)
                            .animation(.easeInOut(duration: 0.3), value: result.rect)

                        // Label badge
                        ObjectLabelBadge(word: word)
                            .position(
                                x: min(max(result.rect.midX, 60), geometry.size.width - 60),
                                y: max(result.rect.minY - 30, 30)
                            )
                            .animation(.easeInOut(duration: 0.3), value: result.rect)
                    }
                }
            }
        }
        .frame(minHeight: 220, maxHeight: 360)
    }
}

private struct ObjectLabelBadge: View {
    let word: DetectedWord

    var body: some View {
        HStack(spacing: 6) {
            Text(word.english)
                .font(.headline)
                .foregroundStyle(.white)
            if !word.pronunciation.isEmpty {
                Text(word.pronunciation)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.teal, in: Capsule())
        .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
    }
}

/// Result of converting normalized coordinates to frame coordinates
private struct BoxConversionResult {
    let rect: CGRect
    let isValid: Bool
}

/// Converts normalized [0-1] coordinates to frame coordinates
private func normalizedBoxToFrame(_ box: [Double], imageSize: CGSize, fitting frameSize: CGSize) -> BoxConversionResult {
    guard box.count >= 4 else { return BoxConversionResult(rect: .zero, isValid: false) }

    let x = box[0] // normalized x (0-1)
    let y = box[1] // normalized y (0-1)
    let w = box[2] // normalized width (0-1)
    let h = box[3] // normalized height (0-1)

    // Calculate scale to fit image in frame while maintaining aspect ratio
    let imageAspect = imageSize.width / imageSize.height
    let frameAspect = frameSize.width / frameSize.height

    let scale: CGFloat
    let offsetX: CGFloat
    let offsetY: CGFloat

    if imageAspect > frameAspect {
        // Image is wider - fit to width
        scale = frameSize.width / imageSize.width
        offsetX = 0
        offsetY = (frameSize.height - imageSize.height * scale) / 2
    } else {
        // Image is taller - fit to height
        scale = frameSize.height / imageSize.height
        offsetX = (frameSize.width - imageSize.width * scale) / 2
        offsetY = 0
    }

    let scaledWidth = CGFloat(w) * imageSize.width * scale
    let scaledHeight = CGFloat(h) * imageSize.height * scale
    let scaledX = CGFloat(x) * imageSize.width * scale + offsetX
    let scaledY = CGFloat(y) * imageSize.height * scale + offsetY

    let rect = CGRect(x: scaledX, y: scaledY, width: scaledWidth, height: scaledHeight)

    // Validate the box is reasonable (positive size, within bounds)
    let isValid = scaledWidth > 10 && scaledHeight > 10 &&
                  rect.maxX >= 0 && rect.minX <= frameSize.width &&
                  rect.maxY >= 0 && rect.minY <= frameSize.height

    return BoxConversionResult(rect: rect, isValid: isValid)
}
