import Foundation
import CoreImage
import UIKit
import Vision

struct RecognitionResult {
    let words: [DetectedWord]
    let subjectImageData: Data
}

private struct TextAnalysis {
    let hints: [String]
    let looksLikeScreenshot: Bool
}

actor WordRecognizer {
    static let shared = WordRecognizer()

    enum RecognitionError: LocalizedError {
        case invalidResponse
        case noResults

        var errorDescription: String? {
            switch self {
            case .invalidResponse: return "模型返回的数据格式无法识别"
            case .noResults: return "没有识别到适合学习的物体"
            }
        }
    }

    func recognize(imageData: Data) async throws -> RecognitionResult {
        try Task.checkCancellation()
        do {
            let result = try await recognizeImage(imageData: imageData)
            try Task.checkCancellation()
            await LlamaRuntime.shared.unload()
            return result
        } catch {
            await LlamaRuntime.shared.unload()
            throw error
        }
    }

    private func recognizeImage(imageData: Data) async throws -> RecognitionResult {
        let resizedData = resizedImageData(from: imageData)
        let textAnalysis = textAnalysis(from: resizedData)
        let textHints = textAnalysis.hints
        let screenshotPhotoData = textAnalysis.looksLikeScreenshot
            ? screenshotPhotoImageData(from: resizedData)
            : nil
        let visionHints = classificationHints(from: screenshotPhotoData ?? resizedData)
        let subjectImageData = foregroundImageData(from: screenshotPhotoData ?? resizedData)
        let focusedImageData = screenshotPhotoData ?? subjectImageData
        let displayImageData = focusedImageData ?? resizedData
        var analysisImages: [(data: Data, description: String)]
        if textAnalysis.looksLikeScreenshot {
            analysisImages = []
            if let screenshotPhotoData {
                analysisImages.append(
                    (screenshotPhotoData, "the central photo crop extracted from an app screenshot"))
            }
            if let subjectImageData, subjectImageData != screenshotPhotoData {
                analysisImages.append(
                    (subjectImageData, "a foreground-focused crop of the screenshot photo"))
            }
            analysisImages.append(
                (resizedData, "the original screenshot, ignoring app chrome and surrounding interface text"))
        } else {
            analysisImages = [
                (resizedData, "the original photo with scene context")
            ]
            if let subjectImageData, subjectImageData != resizedData {
                analysisImages.append((subjectImageData, "a foreground-focused crop for inspecting fine shape details"))
            }
        }

        var receivedValidPayload = false
        for (attempt, analysisImage) in analysisImages.enumerated() {
            try Task.checkCancellation()
            let output = try await LlamaRuntime.shared.generateWithImage(
                system: systemPrompt,
                userText: userPrompt(
                    visionHints: visionHints,
                    textHints: textHints,
                    imageDescription: analysisImage.description,
                    retry: attempt > 0),
                imageData: analysisImage.data)

            guard let payload = decodePayload(from: output, visionHints: visionHints) else { continue }
            receivedValidPayload = true
            let words = makeWords(from: payload)
            if !words.isEmpty {
                let refinedWords = try await refineGenericWords(
                    imageData: focusedImageData ?? resizedData,
                    words: words,
                    visionHints: visionHints,
                    textHints: textHints,
                    imageDescription: "the focused photo crop")
                try Task.checkCancellation()
                let mergedWords = mergeWords(primary: words, refined: refinedWords)
                let stillOnlyGeneric = mergedWords.allSatisfy { isGenericCandidate($0.english) }
                if !stillOnlyGeneric || attempt == analysisImages.count - 1 {
                    return RecognitionResult(words: mergedWords, subjectImageData: displayImageData)
                }
            }
        }

        throw receivedValidPayload ? RecognitionError.noResults : RecognitionError.invalidResponse
    }

    private var systemPrompt: String {
        """
        You identify real-world physical objects in photos for English vocabulary learning.
        Return the most specific everyday English noun that the visual evidence supports.
        This includes objects, food, animals, plants, medicines, clothing, electronics,
        books, toys, places, buildings, parks, landmarks, natural features, landscapes,
        sculptures, paintings, and visible performances. Do not stop at a broad hypernym
        such as tool, fruit, medicine, building, artwork, scenery, or equipment when a
        specific name is plausible.
        Do not output text, signs, logos, numbers, or abstract concepts as objects. You may
        use OCR and classification hints as weak clues, but verify every object against
        visible shape, material, context, and likely use.
        """
    }

    private func userPrompt(visionHints: [String], textHints: [String],
                            imageDescription: String, retry: Bool) -> String {
        let hints = visionHints.isEmpty ? "none" : visionHints.joined(separator: ", ")
        let textEvidence = textHints.isEmpty ? "none" : textHints.joined(separator: " | ")
        let retryInstruction = retry
            ? "This is a second, closer inspection. Reconsider the first pass and return specific candidates supported by the visible shape; do not fall back to a broad category."
            : "Return up to five distinct visible objects, ordered from most prominent to least prominent."

        return """
        \(retryInstruction)
        The current image view is \(imageDescription). Use the original scene context when
        deciding whether the subject is a food, place, building, artwork, or performance;
        use the focused view to inspect small shape details, handles, tips, textures, and
        packaging. The image view may contain several objects, so do not invent objects
        that are not clearly visible.
        If the image is a screenshot or contains app chrome, ignore the status bar,
        buttons, menus, result labels, and surrounding interface; identify only the
        largest real photograph or physical object inside it.
        Do not return duplicate objects or parts of the same object. Do not return text.
        Use lowercase English words, normally one specific noun or short noun phrase.
        Avoid broad labels such as tool, object, device, equipment, implement, utensil,
        or gadget when a more specific name is visually plausible. Inspect the working
        end, handle, material, and likely everyday use. For a narrow metal personal-care
        item with a small spoon or loop end, consider ear pick or earwax remover only
        when its shape supports that identification.

        \(specificityGuidance)

        Return ONLY valid JSON, with no markdown or explanation:
        {"items":[{"english":"chair","lemma":"chair","chinese":"椅子","pronunciation":"/tʃer/","confidence":0.95}]}

        Each item must contain english, lemma, chinese, pronunciation, and confidence (0-1).
        Use an empty items array only when there is no recognizable physical object at all.

        Weak Vision classification hints: \(hints)
        Weak OCR text hints (supporting evidence only; never return these strings as objects): \(textEvidence)
        /no_think
        """
    }

    private func refineGenericWords(imageData: Data, words: [DetectedWord],
                                    visionHints: [String], textHints: [String],
                                    imageDescription: String) async throws -> [DetectedWord]? {
        try Task.checkCancellation()
        let genericWords = words.filter { isGenericCandidate($0.english) }
        guard !genericWords.isEmpty else { return nil }

        let labels = genericWords.map(\.english).joined(separator: ", ")
        let hints = visionHints.isEmpty ? "none" : visionHints.joined(separator: ", ")
        let textEvidence = textHints.isEmpty ? "none" : textHints.joined(separator: " | ")
        let prompt = """
        The first visual pass returned only broad labels: \(labels).
        Reinspect the same image as a specialist for the relevant visual category.
        Resolve each broad label to the most specific everyday noun supported by visible
        shape, texture, context, and likely use. This image is \(imageDescription).
        Do not return any broad label again. OCR text is only a weak clue and must not be
        returned as an object name.

        \(specificityGuidance)

        Return ONLY valid JSON with 1-3 ranked specific candidates:
        {"items":[{"english":"ear pick","lemma":"ear pick","chinese":"挖耳勺","pronunciation":"/ˈɪr pɪk/","confidence":0.82}]}
        Include only english, lemma, chinese, pronunciation, and confidence.
        Weak Vision hints: \(hints)
        Weak OCR text hints: \(textEvidence)
        /no_think
        """

        guard let output = try? await LlamaRuntime.shared.generateWithImage(
            system: systemPrompt,
            userText: prompt,
            imageData: imageData),
              let payload = decodePayload(from: output) else {
            return nil
        }

        try Task.checkCancellation()
        let refined = makeWords(from: payload)
        guard !refined.isEmpty, refined.contains(where: { !isGenericCandidate($0.english) }) else {
            return nil
        }
        return refined.filter { !isGenericCandidate($0.english) }
    }

    private func mergeWords(primary: [DetectedWord], refined: [DetectedWord]?) -> [DetectedWord] {
        guard let refined, !refined.isEmpty else { return primary }

        var merged: [DetectedWord] = []
        var seen = Set<String>()
        var insertedRefined = false

        func appendUnique(_ word: DetectedWord) {
            guard !seen.contains(word.english) else { return }
            seen.insert(word.english)
            merged.append(word)
        }

        for word in primary {
            if isGenericCandidate(word.english) {
                if !insertedRefined {
                    refined.forEach(appendUnique)
                    insertedRefined = true
                }
            } else {
                appendUnique(word)
            }
        }
        if !insertedRefined {
            refined.forEach(appendUnique)
        }
        return Array(merged.prefix(5))
    }

    private func isGenericCandidate(_ word: String) -> Bool {
        let genericWords = Set([
            "tool", "object", "thing", "item", "device", "equipment", "implement",
            "utensil", "instrument", "gadget", "accessory", "product", "container",
            "material", "part", "fruit", "vegetable", "food", "snack", "drink",
            "beverage", "animal", "plant", "medicine", "drug", "supplement", "pill",
            "household item", "clothing", "electronics", "electronic device", "book",
            "toy", "place", "location", "scene", "building", "structure", "landmark",
            "artwork", "art", "performance", "education", "school supply", "landscape",
            "scenery", "nature", "outdoors", "natural feature", "water", "rock formation"
        ])
        return genericWords.contains(word.lowercased())
    }

    private var specificityGuidance: String {
        """
        Category specificity guide:
        - fruit/vegetable: identify the kind, such as apple, peach, carrot, or broccoli.
        - food/snack/drink: identify the item or preparation, such as sandwich, cookie,
          noodles, coffee, tea, or juice.
        - animal/plant: identify the species or visible type when supported, not just animal
          or plant; use dog, cat, rose, cactus, or bamboo when the image supports it.
        - medicine/supplement: identify the visible form or product, such as tablet,
          capsule, syrup, ointment, inhaler, eye drops, vitamin, fish oil, or protein
          powder; do not infer a disease, active ingredient, dosage, or brand from weak
          visual evidence.
        - household/clothing/electronics: identify the concrete item, such as toothbrush,
          towel, sweater, boots, tablet, television, or headphones.
        - book/toy/education: identify textbook, magazine, doll, puzzle, globe, calculator,
          microscope, or blackboard when visible.
        - natural feature/landscape: identify waterfall, river, stream, lake, mountain,
          cliff, cave, beach, forest, canyon, island, glacier, volcano, or rock formation
          when visible. If a waterfall is clearly the main subject, return waterfall as
          the primary word instead of water, scenery, nature, or landscape.
        - place/building/park/art/performance: identify park, playground, amusement park,
          scenic area, museum, bridge, tower, castle, landmark, statue, sculpture, mural,
          portrait, painting, concert, ballet, dance, parade, or classroom instead of a
          broad category such as place, building, artwork, or performance.
        """
    }

    private func makeWords(from payload: RecognitionPayload) -> [DetectedWord] {
        var seen = Set<String>()
        return payload.items.compactMap { item -> DetectedWord? in
            guard let candidate = cleanedCandidate(item.english),
                  candidate.uppercased() != "EXAMPLE_WORD" else { return nil }

            let english = DictionaryService.canonicalWord(for: candidate)
            guard !english.isEmpty, !seen.contains(english) else { return nil }
            seen.insert(english)

            let definition = DictionaryService.definition(
                for: english,
                modelChinese: item.chinese,
                modelPronunciation: item.pronunciation)
            let candidateLemma = cleanedCandidate(item.lemma ?? "") ?? english
            let rawConfidence = min(max(item.confidence ?? 0.5, 0), 1)
            return DetectedWord(
                english: english,
                lemma: DictionaryService.lemma(for: candidateLemma),
                confidence: isGenericCandidate(english) ? min(rawConfidence, 0.55) : rawConfidence,
                box: nil,
                chinese: definition.chinese,
                pronunciation: definition.pronunciation)
        }
    }

    private func cleanedCandidate(_ value: String) -> String? {
        let lowered = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let withoutArticle = lowered
            .replacingOccurrences(of: "^a ", with: "", options: .regularExpression)
            .replacingOccurrences(of: "^an ", with: "", options: .regularExpression)
            .replacingOccurrences(of: "^the ", with: "", options: .regularExpression)
        let pieces = withoutArticle.split { character in
            !(character.isLetter || character == "-" || character == " ")
        }
        guard !pieces.isEmpty, pieces.count <= 4 else { return nil }
        let result = pieces.joined(separator: " ")
        let rejected = Set(["image", "photo", "background", "text", "logo"])
        return rejected.contains(result) ? nil : result
    }

    private func resizedImageData(from data: Data) -> Data {
        guard let image = UIImage(data: data), let cgImage = image.cgImage else {
            return data
        }

#if targetEnvironment(simulator)
        let maxDimension: CGFloat = 768
#else
        let maxDimension: CGFloat = 1280
#endif
        let longestSide = CGFloat(max(cgImage.width, cgImage.height))
        let normalizedData: Data
        if longestSide <= maxDimension {
            normalizedData = data
        } else {
            let scale = maxDimension / longestSide
            let size = CGSize(width: CGFloat(cgImage.width) * scale,
                              height: CGFloat(cgImage.height) * scale)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = true
            let renderer = UIGraphicsImageRenderer(size: size, format: format)
            let resized = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: size))
            }
            normalizedData = resized.jpegData(compressionQuality: 0.82) ?? data
        }
        return normalizedData
    }

    private func classificationHints(from data: Data) -> [String] {
        guard let image = UIImage(data: data), let cgImage = image.cgImage else { return [] }
        let request = VNClassifyImageRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
            return (request.results ?? [])
                .filter { $0.confidence >= 0.25 }
                .prefix(8)
                .map(\.identifier)
        } catch {
            #if DEBUG
            print("[WordLens] Vision classification skipped: \(error.localizedDescription)")
            #endif
            return []
        }
    }

    private func textAnalysis(from data: Data) -> TextAnalysis {
        guard let image = UIImage(data: data), let cgImage = image.cgImage else {
            return TextAnalysis(hints: [], looksLikeScreenshot: false)
        }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["zh-Hans", "zh-Hant", "en-US"]
        request.minimumTextHeight = 0.015

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
            let recognizedLines: [String] = Array((request.results ?? [])
                .compactMap { observation in
                    guard let candidate = observation.topCandidates(1).first,
                          candidate.confidence >= 0.45 else { return nil }
                    return candidate.string
                        .components(separatedBy: .whitespacesAndNewlines)
                        .filter { !$0.isEmpty }
                        .joined(separator: " ")
                }
                .prefix(24))

            let matchedInterfaceMarkers = Set(
                recognizedLines.flatMap { interfaceTextMarkers(in: $0) })
            let hasAppTitle = !matchedInterfaceMarkers.isDisjoint(
                with: ["wordlens", "mywordbook", "savedwords", "localai", "拍图学词", "seeitlearnit"])
            let hasAppContext = !matchedInterfaceMarkers.isDisjoint(
                with: ["mywordbook", "savedwords", "识别结果", "我的单词本", "拍照", "相册",
                       "cam", "library", "identify", "recognitionfailed"])
            let looksLikeScreenshot = (hasAppTitle && hasAppContext)
                || matchedInterfaceMarkers.count >= 3
            let textHints = recognizedLines
                .filter { isUsableTextHint($0) }
                .prefix(8)
                .map { $0 }

            return TextAnalysis(
                hints: textHints,
                looksLikeScreenshot: looksLikeScreenshot)
        } catch {
            #if DEBUG
            print("[WordLens] OCR skipped: \(error.localizedDescription)")
            #endif
            return TextAnalysis(hints: [], looksLikeScreenshot: false)
        }
    }

    private func isUsableTextHint(_ value: String) -> Bool {
        let hint = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard hint.count >= 2, hint.count <= 48 else { return false }
        guard interfaceTextMarkers(in: hint).isEmpty else { return false }

        let genericOCRWords = Set([
            "tool", "object", "thing", "item", "image", "photo", "background",
            "model", "score", "confidence"
        ])
        guard !genericOCRWords.contains(hint.lowercased()) else { return false }

        let allowed = CharacterSet.letters
            .union(.decimalDigits)
            .union(.whitespacesAndNewlines)
            .union(CharacterSet(charactersIn: "-./%+"))
        guard hint.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return false }

        let letters = hint.unicodeScalars.filter { CharacterSet.letters.contains($0) }.count
        let digits = hint.unicodeScalars.filter { CharacterSet.decimalDigits.contains($0) }.count
        let meaningful = letters + digits
        guard meaningful >= 2 else { return false }
        return Double(meaningful) / Double(max(hint.unicodeScalars.count, 1)) >= 0.65
    }

    private func interfaceTextMarkers(in value: String) -> Set<String> {
        let normalized = value
            .lowercased()
            .unicodeScalars
            .filter { CharacterSet.letters.contains($0)
                || CharacterSet.decimalDigits.contains($0)
                || (0x4E00...0x9FFF).contains($0.value) }
            .map(String.init)
            .joined()

        guard !normalized.isEmpty else { return [] }
        return Set(interfaceTextMarkersList.filter { marker in
            normalized == marker || normalized.contains(marker)
        })
    }

    private var interfaceTextMarkersList: [String] {
        [
            "wordlens", "mywordbook", "savedwords", "savedwordswillappearhere", "localai",
            "localaiisidentifying", "recognitionfailed", "recognitionfailedtryaclearerphoto",
            "seeitlearnit", "cam", "library", "identify",
            "拍图学词", "识别结果", "我的单词本", "拍照", "相册"
        ]
    }

    /// WordLens screenshots place the selected photo in the middle of the screen.
    /// Cropping that region prevents the status bar, controls, and old result labels
    /// from competing with the actual subject in the vision model.
    private func screenshotPhotoImageData(from data: Data) -> Data? {
        guard let image = UIImage(data: data), let cgImage = image.cgImage else {
            return nil
        }

        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        let rectangleRequest = VNDetectRectanglesRequest()
        rectangleRequest.minimumAspectRatio = 0.35
        rectangleRequest.maximumAspectRatio = 1.0
        rectangleRequest.minimumSize = 0.24
        rectangleRequest.maximumObservations = 8
        rectangleRequest.quadratureTolerance = 20

        let detectedPhotoRect: CGRect?
        if (try? handler.perform([rectangleRequest])) != nil {
            detectedPhotoRect = rectangleRequest.results?
                .map(\.boundingBox)
                .filter { rect in
                    rect.width >= 0.40 && rect.height >= 0.24
                        && rect.minY >= 0.12 && rect.maxY <= 0.88
                }
                .max { lhs, rhs in
                    lhs.width * lhs.height < rhs.width * rhs.height
                }
        } else {
            detectedPhotoRect = nil
        }

        // Vision coordinates start at the lower-left; CGImage coordinates start
        // at the upper-left.
        guard let detectedPhotoRect else { return nil }
        let cropRect = CGRect(
            x: width * detectedPhotoRect.minX,
            y: height * (1 - detectedPhotoRect.maxY),
            width: width * detectedPhotoRect.width,
            height: height * detectedPhotoRect.height).integral
        guard let cropped = cgImage.cropping(to: cropRect) else { return nil }

        let croppedImage = UIImage(cgImage: cropped)
        return croppedImage.jpegData(compressionQuality: 0.86)
    }

    /// Mirrors Photos' subject lifting with the public Vision API. The model
    /// still receives the original image whenever Vision cannot isolate a
    /// useful foreground instance.
    private func foregroundImageData(from data: Data) -> Data? {
        guard let image = UIImage(data: data), let cgImage = image.cgImage else {
            return nil
        }

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        let request = VNGenerateForegroundInstanceMaskRequest()
        do {
            try handler.perform([request])
            guard let observation = request.results?.first,
                  !observation.allInstances.isEmpty else {
                return nil
            }

            let maskedBuffer = try observation.generateMaskedImage(
                ofInstances: observation.allInstances,
                from: handler,
                croppedToInstancesExtent: true)
            let maskedImage = CIImage(cvPixelBuffer: maskedBuffer)
            let context = CIContext(options: nil)
            guard let maskedCGImage = context.createCGImage(maskedImage, from: maskedImage.extent) else {
                return nil
            }

            let foreground = UIImage(cgImage: maskedCGImage)
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = true
            let renderer = UIGraphicsImageRenderer(size: foreground.size, format: format)
            let composited = renderer.image { rendererContext in
                UIColor.white.setFill()
                rendererContext.fill(CGRect(origin: .zero, size: foreground.size))
                foreground.draw(in: CGRect(origin: .zero, size: foreground.size))
            }
            return composited.jpegData(compressionQuality: 0.86)
        } catch {
            #if DEBUG
            print("[WordLens] foreground extraction skipped: \(error.localizedDescription)")
            #endif
            return nil
        }
    }

    private func decodePayload(from output: String,
                               visionHints: [String] = []) -> RecognitionPayload? {
        let bytes = Array(output.utf8)
        var candidates: [Data] = []
        var start: Int?
        var depth = 0
        var inString = false
        var escaped = false

        for (index, byte) in bytes.enumerated() {
            if inString {
                if escaped {
                    escaped = false
                } else if byte == 92 {
                    escaped = true
                } else if byte == 34 {
                    inString = false
                }
                continue
            }
            if byte == 34 {
                inString = true
            } else if byte == 123 {
                if depth == 0 { start = index }
                depth += 1
            } else if byte == 125, depth > 0 {
                depth -= 1
                if depth == 0, let start {
                    candidates.append(Data(bytes[start...index]))
                }
            }
        }

        for candidate in candidates {
            if let payload = try? JSONDecoder().decode(RecognitionPayload.self, from: candidate) {
                return payload
            }
        }

        if let start = bytes.firstIndex(of: 91),
           let end = bytes.lastIndex(of: 93),
           start < end {
            let arrayData = Data(bytes[start...end])
            if let items = try? JSONDecoder().decode([RawDetectedWord].self, from: arrayData) {
                return RecognitionPayload(items: items)
            }
        }

        // Some small local-VLM generations follow the instruction semantically but
        // omit the JSON wrapper. Recover only a closed vocabulary of concrete visual
        // labels, preferably supported by Apple's classification hints.
        let fallbackCandidates = [
            "rock formation", "waterfall", "volcano", "glacier", "canyon", "island",
            "mountain", "stream", "river", "lake", "cliff", "cave", "forest", "beach"
        ]
        let outputText = output.lowercased()
        let hintText = visionHints.map { $0.lowercased() }.joined(separator: " ")
        let outputCandidate = fallbackCandidates.first { outputText.contains($0) }
        let hintCandidate = fallbackCandidates.first { hintText.contains($0) }
        if let candidate = outputCandidate ?? hintCandidate,
           outputCandidate != nil || visionHints.contains(where: { $0.lowercased() == candidate }) {
            let confidence = outputCandidate == nil ? 0.55 : 0.65
            return RecognitionPayload(items: [
                RawDetectedWord(
                    english: candidate,
                    lemma: nil,
                    confidence: confidence,
                    box: nil,
                    chinese: nil,
                    pronunciation: nil)
            ])
        }
        return nil
    }
}
