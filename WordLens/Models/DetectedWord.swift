import Foundation

struct DetectedWord: Codable, Identifiable, Hashable {
    let id: UUID
    let english: String
    let lemma: String
    let confidence: Double
    let box: [Double]?
    let chinese: String
    let pronunciation: String

    init(id: UUID = UUID(), english: String, lemma: String, confidence: Double,
         box: [Double]? = nil, chinese: String, pronunciation: String) {
        self.id = id
        self.english = english
        self.lemma = lemma
        self.confidence = confidence
        self.box = box
        self.chinese = chinese
        self.pronunciation = pronunciation
    }
}

struct RecognitionPayload: Decodable {
    let items: [RawDetectedWord]
}

struct RawDetectedWord: Decodable {
    let english: String
    let lemma: String?
    let confidence: Double?
    let box: [Double]?
    let chinese: String?
    let pronunciation: String?
}
