import ImageIO
import PhotosUI
import SwiftUI
import UIKit

/// Main ContentView for WordLens (English version)
struct ContentViewEN: View {
    @EnvironmentObject private var wordBook: WordBookStore
    @ObservedObject private var modelStore = ModelStore.shared

    @State private var photoItem: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var imageData: Data?
    @State private var results: [DetectedWord] = []
    @State private var isRecognizing = false
    @State private var statusText = "Take a photo of an object to start learning English"
    @State private var errorMessage: String?
    @State private var showingCamera = false
    @State private var showingModelSetup = false
    @State private var showingCameraUnavailable = false
    @State private var isPreparingImage = false
    @State private var activeImageRequestID: UUID?
    @State private var activeRecognitionID: UUID?
    @State private var photoLoadTask: Task<Void, Never>?
    @State private var recognitionTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    intro
                    photoArea
                    actionBar
                    resultArea
                    wordBookArea
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("WordLens")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    NavigationLink {
                        WordBookViewEN()
                    } label: {
                        Image(systemName: "books.vertical")
                    }
                    .accessibilityLabel("Word Book")

                    NavigationLink {
                        ReviewViewEN()
                    } label: {
                        Image(systemName: "rectangle.and.pencil.and.ellipsis")
                    }
                    .accessibilityLabel("Review")

                    Button {
                        showingModelSetup = true
                    } label: {
                        Image(systemName: modelStore.isInstalled ? "checkmark.circle" : "cpu")
                    }
                    .accessibilityLabel("Model Settings")
                }
            }
            .sheet(isPresented: $showingCamera) {
                CameraPicker(
                    onImage: { picked in
                        showingCamera = false
                        prepareCameraImage(picked)
                    },
                    onCancel: { showingCamera = false })
            }
            .sheet(isPresented: $showingModelSetup) {
                ModelSetupView()
            }
            .alert("Camera Unavailable", isPresented: $showingCameraUnavailable) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("This device has no camera. You can select a photo from your library.")
            }
            .alert("Recognition Failed", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "Please try again")
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                preparePhotoItem(item)
            }
            .onDisappear {
                photoLoadTask?.cancel()
                cancelRecognition()
            }
#if DEBUG
            .task {
                await loadDebugImageIfRequested()
            }
#endif
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("See it, Learn it")
                .font(.title2.weight(.bold))
            Text(statusText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var photoArea: some View {
        Group {
            if let image {
                if !results.isEmpty, let firstResult = results.first {
                    ObjectHighlightView(
                        image: image,
                        boundingBox: firstResult.box,
                        word: firstResult
                    )
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(alignment: .topTrailing) {
                        Button {
                            removeImage()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.caption.weight(.bold))
                                .padding(9)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .padding(12)
                        .accessibilityLabel("Remove photo")
                    }
                } else {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 220, maxHeight: 360)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(alignment: .topTrailing) {
                            Button {
                                removeImage()
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.caption.weight(.bold))
                                    .padding(9)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                            .padding(12)
                            .accessibilityLabel("Remove photo")
                        }
                }
            } else {
                ContentUnavailableView {
                    Label("No Photo Yet", systemImage: "camera.viewfinder")
                } description: {
                    Text("Take a photo of an object to learn its English name")
                }
                .frame(maxWidth: .infinity)
                .frame(height: 260)
                .background(.background, in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            Button {
                guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
                    showingCameraUnavailable = true
                    return
                }
                showingCamera = true
            } label: {
                Label("Cam", systemImage: "camera.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.teal)
            .disabled(isRecognizing || isPreparingImage)

            PhotosPicker(selection: $photoItem, matching: .images) {
                Label("Library", systemImage: "photo.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(isRecognizing || isPreparingImage)

            Button {
                if isRecognizing {
                    cancelRecognition()
                } else {
                    recognize()
                }
            } label: {
                if isRecognizing {
                    Label("Cancel", systemImage: "xmark")
                        .frame(maxWidth: .infinity)
                } else if isPreparingImage {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Label("Identify", systemImage: "sparkles")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.bordered)
            .disabled(imageData == nil || isPreparingImage)
        }
    }

    @ViewBuilder
    private var resultArea: some View {
        if !results.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Results")
                    .font(.headline)
                ForEach(results) { word in
                    WordResultRowEN(word: word, isSaved: wordBook.contains(word)) {
                        if !wordBook.add(word, imageData: imageData) {
                            errorMessage = wordBook.lastError ?? "Could not save this word"
                        }
                    } onSpeak: {
                        SpeechService.shared.speak(word.english)
                    }
                }
            }
        }
    }

    private var wordBookArea: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("My Word Book")
                    .font(.headline)
                Spacer()
                NavigationLink("View all", destination: WordBookViewEN())
                    .font(.caption.weight(.medium))
            }

            if wordBook.dueCount > 0 {
                NavigationLink {
                    ReviewViewEN()
                } label: {
                    Label("Review \(wordBook.dueCount) due words", systemImage: "repeat")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .tint(.teal)
            }

            if wordBook.entries.isEmpty {
                Text("Saved words will appear here.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(.background, in: RoundedRectangle(cornerRadius: 12))
            } else {
                Text("\(wordBook.entries.count) words")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(wordBook.entries.prefix(5)) { entry in
                    HStack(spacing: 12) {
                        if let url = wordBook.imageURL(for: entry),
                           let savedImage = UIImage(contentsOfFile: url.path) {
                            Image(uiImage: savedImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 52, height: 52)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        } else {
                            Image(systemName: "photo")
                                .frame(width: 52, height: 52)
                                .background(Color.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(entry.english)
                                .font(.headline)
                            Text(entry.chinese)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            SpeechService.shared.speak(entry.english)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Play pronunciation for \(entry.english)")
                    }
                    .padding(12)
                    .background(.background, in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }

    private func applyPreparedImageData(_ data: Data) throws {
        guard let preparedImage = UIImage(data: data) else {
            throw ImagePreparationError.invalidImage
        }
        image = preparedImage
        imageData = data
        results = []
        errorMessage = nil
        photoItem = nil
        statusText = "Tap Identify to find objects in the image"
    }

    private func preparePhotoItem(_ item: PhotosPickerItem) {
        let requestID = beginImageRequest()
        photoLoadTask = Task { @MainActor in
            defer { finishImageRequest(requestID) }
            do {
                guard let sourceData = try await item.loadTransferable(type: Data.self) else {
                    throw ImagePreparationError.loadFailed
                }
                try Task.checkCancellation()
                let preparedData = await Task.detached(priority: .userInitiated) {
                    ImagePreprocessor.downsampledJPEGData(from: sourceData)
                }.value
                try Task.checkCancellation()
                guard activeImageRequestID == requestID, let preparedData else { return }
                try applyPreparedImageData(preparedData)
            } catch is CancellationError {
                return
            } catch {
                guard activeImageRequestID == requestID else { return }
                errorMessage = error.localizedDescription
                statusText = "Could not load this photo"
            }
        }
    }

    private func prepareCameraImage(_ sourceImage: UIImage) {
        let requestID = beginImageRequest()
        photoLoadTask = Task { @MainActor in
            defer { finishImageRequest(requestID) }
            let thumbnail = await sourceImage.byPreparingThumbnail(
                ofSize: ImagePreprocessor.maximumSize)
            let sourcePixelSize = CGSize(
                width: sourceImage.size.width * sourceImage.scale,
                height: sourceImage.size.height * sourceImage.scale)
            let fallbackIsSmallEnough = max(sourcePixelSize.width, sourcePixelSize.height)
                <= CGFloat(ImagePreprocessor.maximumPixelDimension)
            guard !Task.isCancelled, activeImageRequestID == requestID,
                  let preparedImage = thumbnail ?? (fallbackIsSmallEnough ? sourceImage : nil),
                  let data = preparedImage.jpegData(compressionQuality: 0.82) else {
                errorMessage = ImagePreparationError.invalidImage.localizedDescription
                statusText = "Could not prepare this photo"
                return
            }
            do {
                try applyPreparedImageData(data)
            } catch {
                errorMessage = error.localizedDescription
                statusText = "Could not load this photo"
            }
        }
    }

    @discardableResult
    private func beginImageRequest() -> UUID {
        photoLoadTask?.cancel()
        cancelRecognition()
        let requestID = UUID()
        activeImageRequestID = requestID
        isPreparingImage = true
        statusText = "Preparing photo..."
        return requestID
    }

    private func finishImageRequest(_ requestID: UUID) {
        guard activeImageRequestID == requestID else { return }
        activeImageRequestID = nil
        photoLoadTask = nil
        isPreparingImage = false
    }

    private func removeImage() {
        photoLoadTask?.cancel()
        activeImageRequestID = nil
        photoLoadTask = nil
        isPreparingImage = false
        cancelRecognition()
        image = nil
        imageData = nil
        results = []
        photoItem = nil
        errorMessage = nil
        statusText = "Take a photo of an object to start learning English"
    }

    private func recognize() {
        guard let imageData else { return }
        guard modelStore.isInstalled else {
            showingModelSetup = true
            return
        }
        isRecognizing = true
        let recognitionID = UUID()
        activeRecognitionID = recognitionID
        statusText = "Local AI is identifying..."
        #if DEBUG
        print("[WordLens] starting local recognition, imageBytes=\(imageData.count)")
        #endif
        recognitionTask = Task { @MainActor in
            defer {
                if activeRecognitionID == recognitionID {
                    activeRecognitionID = nil
                    recognitionTask = nil
                    isRecognizing = false
                }
            }
            do {
                let recognition = try await WordRecognizer.shared.recognize(imageData: imageData)
                try Task.checkCancellation()
                guard activeRecognitionID == recognitionID else { return }
                self.results = recognition.words
                if let subjectImage = UIImage(data: recognition.subjectImageData) {
                    self.image = subjectImage
                    self.imageData = recognition.subjectImageData
                }
                self.statusText = "Identify complete, save words to your word book"
                #if DEBUG
                print("[WordLens] recognition succeeded: \(recognition.words.map(\.english).joined(separator: ", "))")
                #endif
            } catch {
                guard !Task.isCancelled, activeRecognitionID == recognitionID else { return }
                self.errorMessage = error.localizedDescription
                self.statusText = "Recognition failed, try a clearer photo"
                #if DEBUG
                print("[WordLens] recognition failed: \(error.localizedDescription)")
                #endif
            }
        }
    }

    private func cancelRecognition() {
        recognitionTask?.cancel()
        recognitionTask = nil
        activeRecognitionID = nil
        if isRecognizing {
            statusText = imageData == nil
                ? "Take a photo of an object to start learning English"
                : "Recognition cancelled"
        }
        isRecognizing = false
    }

#if DEBUG
    private func loadDebugImageIfRequested() async {
        let arguments = CommandLine.arguments
        guard let flagIndex = arguments.firstIndex(of: "-debugImagePath"),
              arguments.indices.contains(flagIndex + 1) else { return }
        let path = arguments[flagIndex + 1]
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else {
            print("[WordLens] debug image unavailable: \(path)")
            return
        }
        guard let preparedData = await Task.detached(priority: .userInitiated, operation: {
            ImagePreprocessor.downsampledJPEGData(from: data)
        }).value else {
            print("[WordLens] debug image could not be prepared: \(path)")
            return
        }
        try? applyPreparedImageData(preparedData)
        guard arguments.contains("-debugAutoRecognize") else { return }
        recognize()
    }
#endif
}

private struct WordResultRowEN: View {
    let word: DetectedWord
    let isSaved: Bool
    let onSave: () -> Void
    let onSpeak: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(word.english)
                    .font(.title3.weight(.semibold))
                Text(word.chinese)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Confidence \(Int(word.confidence * 100))%")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            Button(action: onSpeak) {
                Image(systemName: "speaker.wave.2.fill")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Play pronunciation for \(word.english)")
            Button(action: onSave) {
                Image(systemName: isSaved ? "checkmark.circle.fill" : "plus.circle.fill")
                    .foregroundStyle(isSaved ? .green : .teal)
            }
            .buttonStyle(.borderless)
            .disabled(isSaved)
            .accessibilityLabel(isSaved ? "Saved" : "Add to word book")
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 12))
    }
}

private enum ImagePreparationError: LocalizedError {
    case invalidImage
    case loadFailed

    var errorDescription: String? {
        switch self {
        case .invalidImage: return "The selected file is not a supported image"
        case .loadFailed: return "The selected photo could not be loaded"
        }
    }
}

private enum ImagePreprocessor {
    static let maximumPixelDimension = 1_280
    static let maximumSize = CGSize(
        width: maximumPixelDimension,
        height: maximumPixelDimension)

    static func downsampledJPEGData(from data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maximumPixelDimension,
            kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(
            source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: thumbnail).jpegData(compressionQuality: 0.82)
    }
}
