import Foundation
import Combine

struct WordEntry: Codable, Identifiable, Hashable {
    let id: UUID
    let english: String
    let chinese: String
    let pronunciation: String
    let confidence: Double
    let imageFileName: String?
    let createdAt: Date
    var nextReviewDate: Date
    var reviewStage: Int
    var reviewCount: Int
    var correctCount: Int

    private enum CodingKeys: String, CodingKey {
        case id, english, chinese, pronunciation, confidence, imageFileName, createdAt
        case nextReviewDate, reviewStage, reviewCount, correctCount
    }

    init(id: UUID = UUID(), english: String, chinese: String, pronunciation: String,
         confidence: Double, imageFileName: String?, createdAt: Date = Date(),
         nextReviewDate: Date? = nil, reviewStage: Int = 0, reviewCount: Int = 0,
         correctCount: Int = 0) {
        self.id = id
        self.english = english
        self.chinese = chinese
        self.pronunciation = pronunciation
        self.confidence = confidence
        self.imageFileName = imageFileName
        self.createdAt = createdAt
        self.nextReviewDate = nextReviewDate ?? createdAt
        self.reviewStage = reviewStage
        self.reviewCount = reviewCount
        self.correctCount = correctCount
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let createdAt = try container.decode(Date.self, forKey: .createdAt)
        id = try container.decode(UUID.self, forKey: .id)
        english = try container.decode(String.self, forKey: .english)
        chinese = try container.decode(String.self, forKey: .chinese)
        pronunciation = try container.decode(String.self, forKey: .pronunciation)
        confidence = try container.decode(Double.self, forKey: .confidence)
        imageFileName = try container.decodeIfPresent(String.self, forKey: .imageFileName)
        self.createdAt = createdAt
        nextReviewDate = try container.decodeIfPresent(Date.self, forKey: .nextReviewDate)
            ?? createdAt
        let storedStage = try container.decodeIfPresent(Int.self, forKey: .reviewStage) ?? 0
        reviewStage = min(max(0, storedStage), 7)
        reviewCount = max(0, try container.decodeIfPresent(Int.self, forKey: .reviewCount) ?? 0)
        correctCount = max(0, try container.decodeIfPresent(Int.self, forKey: .correctCount) ?? 0)
    }
}

enum ReviewRating: String, CaseIterable {
    case again
    case hard
    case good
    case easy
}

@MainActor
final class WordBookStore: ObservableObject {
    @Published private(set) var entries: [WordEntry] = []
    @Published private(set) var lastError: String?

    private static let reviewIntervals: [TimeInterval] = [
        0,
        60 * 60,
        24 * 60 * 60,
        3 * 24 * 60 * 60,
        7 * 24 * 60 * 60,
        14 * 24 * 60 * 60,
        30 * 24 * 60 * 60,
        90 * 24 * 60 * 60,
    ]

    private let directory: URL
    private let indexURL: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        directory = base.appendingPathComponent("WordLens", isDirectory: true)
        indexURL = directory.appendingPathComponent("wordbook.json")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        load()
    }

    func contains(_ word: DetectedWord) -> Bool {
        entries.contains { $0.english.caseInsensitiveCompare(word.english) == .orderedSame }
    }

    @discardableResult
    func add(_ word: DetectedWord, imageData: Data?) -> Bool {
        guard !contains(word) else { return false }
        lastError = nil

        let fileName: String?
        if let imageData {
            let candidate = "\(UUID().uuidString).jpg"
            do {
                try imageData.write(
                    to: directory.appendingPathComponent(candidate), options: .atomic)
                fileName = candidate
            } catch {
                lastError = "图片保存失败：\(error.localizedDescription)"
                return false
            }
        } else {
            fileName = nil
        }

        let previousEntries = entries
        entries.insert(WordEntry(
            id: UUID(), english: word.english, chinese: word.chinese,
            pronunciation: word.pronunciation, confidence: word.confidence,
            imageFileName: fileName, createdAt: Date()), at: 0)
        do {
            try persist()
            return true
        } catch {
            entries = previousEntries
            if let fileName {
                try? FileManager.default.removeItem(at: directory.appendingPathComponent(fileName))
            }
            lastError = "单词本保存失败：\(error.localizedDescription)"
            return false
        }
    }

    var dueEntries: [WordEntry] {
        let now = Date()
        return entries
            .filter { $0.nextReviewDate <= now }
            .sorted {
                if $0.nextReviewDate == $1.nextReviewDate {
                    return $0.createdAt < $1.createdAt
                }
                return $0.nextReviewDate < $1.nextReviewDate
            }
    }

    var dueCount: Int {
        dueEntries.count
    }

    func entry(id: UUID) -> WordEntry? {
        entries.first { $0.id == id }
    }

    @discardableResult
    func delete(_ entry: WordEntry) -> Bool {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else {
            return false
        }

        lastError = nil
        let previousEntries = entries
        entries.remove(at: index)
        do {
            try persist()
            if let imageFileName = entry.imageFileName {
                try? FileManager.default.removeItem(
                    at: directory.appendingPathComponent(imageFileName))
            }
            return true
        } catch {
            entries = previousEntries
            lastError = "单词删除失败：\(error.localizedDescription)"
            return false
        }
    }

    @discardableResult
    func recordReview(for entry: WordEntry, rating: ReviewRating) -> Bool {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else {
            lastError = "找不到要复习的单词"
            return false
        }

        lastError = nil
        let previousEntries = entries
        var updated = entries[index]
        let now = Date()
        updated.reviewCount += 1

        switch rating {
        case .again:
            updated.reviewStage = 0
            updated.nextReviewDate = now.addingTimeInterval(10 * 60)
        case .hard:
            updated.reviewStage = max(1, updated.reviewStage)
            let interval = Self.reviewIntervals[updated.reviewStage] * 0.6
            updated.nextReviewDate = now.addingTimeInterval(max(60 * 60, interval))
        case .good:
            updated.reviewStage = min(updated.reviewStage + 1, Self.reviewIntervals.count - 1)
            updated.nextReviewDate = now.addingTimeInterval(Self.reviewIntervals[updated.reviewStage])
            updated.correctCount += 1
        case .easy:
            updated.reviewStage = min(updated.reviewStage + 2, Self.reviewIntervals.count - 1)
            let interval = Self.reviewIntervals[updated.reviewStage] * 1.3
            updated.nextReviewDate = now.addingTimeInterval(interval)
            updated.correctCount += 1
        }

        entries[index] = updated
        do {
            try persist()
            return true
        } catch {
            entries = previousEntries
            lastError = "复习记录保存失败：\(error.localizedDescription)"
            return false
        }
    }

    func imageURL(for entry: WordEntry) -> URL? {
        guard let imageFileName = entry.imageFileName else { return nil }
        let url = directory.appendingPathComponent(imageFileName)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([WordEntry].self, from: data) else { return }
        entries = decoded
    }

    private func persist() throws {
        let data = try JSONEncoder().encode(entries)
        try data.write(to: indexURL, options: .atomic)
    }
}
