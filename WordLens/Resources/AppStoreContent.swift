import Foundation

/// App Store Connect metadata for WordLens
/// Use this content when submitting to App Store

enum AppStoreContent {
    // MARK: - Basic Info
    static let appName = "拍图学词"
    static let subtitle = "拍照学英语单词"
    static let category = "教育"
    static let subcategory = "教育"

    // MARK: - Keywords (up to 100 characters total, comma-separated)
    static let keywords = [
        "英语学习",
        "背单词",
        "拍照翻译",
        "英语词典",
        "单词本",
        "学英语",
        "AI识别",
        "英文学习",
        "词汇",
        "口语"
    ].joined(separator: ",")

    // MARK: - Privacy URLs
    static let privacyPolicyURL = "https://github.com/fayjlu-tech/WordLens/blob/main/PRIVACY_POLICY.md"
    static let supportURL = "https://github.com/fayjlu-tech/WordLens/issues"
    static let marketingURL = "https://github.com/fayjlu-tech/WordLens"

    // MARK: - Contact
    static let reviewContactFirstName = "Wen"
    static let reviewContactLastName = "Zheng"
    static let reviewContactPhone = "+86-18611384411"
    static let reviewContactEmail = "mosquito99@126.com"

    // MARK: - Localizations
    static var localizations: [LocalizationContent] {
        [
            LocalizationContent(locale: "zh-Hans", content: chineseSimplified),
            LocalizationContent(locale: "zh-Hant", content: chineseTraditional),
            LocalizationContent(locale: "en-US", content: english),
        ]
    }

    // MARK: - Chinese Simplified
    static let chineseSimplified = LocalizationData(
        name: "拍图学词",
        subtitle: "拍照学英语单词",
        description: """
        拍图学词是一款创新的英语单词学习应用，让你通过拍摄身边物品学习英文单词。

        【核心功能】

        📷 拍照识别
        拍摄任意物品，AI 瞬间识别并提供英文名称、音标和中文释义

        🎯 物体优先识别
        专为识别真实物体设计，过滤背景文字，专注学习常见物品

        📚 本地离线模型
        采用 Qwen3-VL-2B 本地 AI 模型，无需网络，保护隐私

        📝 单词本
        收藏学习成果，随时复习回顾

        🔊 语音发音
        点击即可听标准美式发音

        【适用场景】

        • 学习日常物品的英文表达
        • 出国旅行时快速查询物品名称
        • 英语启蒙教育
        • 扩充词汇量

        【支持设备】

        支持 iPhone 15 Pro、iPhone 15 Pro Max、iPhone 16 Pro、iPhone 16 Pro Max，以及 iPhone 17 全系和后续 iPhone 机型（iOS 17+）

        约 1.6GB 模型下载，离线使用
        """,
        whatsNew: """
        【版本 1.0】

        首次发布
        • 拍照识别物品英文名称
        • 本地 AI 离线识别
        • 单词本收藏功能
        • 语音发音
        """,
        keywords: keywords,
        marketingURL: marketingURL,
        supportURL: supportURL,
        privacyPolicyURL: privacyPolicyURL
    )

    // MARK: - Chinese Traditional
    static let chineseTraditional = LocalizationData(
        name: "拍圖學詞",
        subtitle: "拍照學英語單詞",
        description: """
        拍圖學詞是一款創新的英語單詞學習應用，讓你透過拍攝身邊物品學習英文單詞。

        【核心功能】

        📷 拍照識別
        拍攝任意物品，AI 瞬間識別並提供英文名稱、音標和中文釋義

        🎯 物體優先識別
        專為識別真實物體設計，過濾背景文字，專注學習常見物品

        📚 本地離線模型
        採用 Qwen3-VL-2B 本地 AI 模型，無需網絡，保護隱私

        📝 單詞本
        收藏學習成果，隨時複習回顧

        🔊 語音發音
        點擊即可聽標準美式發音

        【適用場景】

        • 學習日常物品的英文表達
        • 出國旅行時快速查詢物品名稱
        • 英語啟蒙教育
        • 擴充詞彙量

        【支援設備】

        支援 iPhone 15 Pro、iPhone 15 Pro Max、iPhone 16 Pro、iPhone 16 Pro Max，以及 iPhone 17 全系列和後續 iPhone 機型（iOS 17+）

        約 1.6GB 模型下載，離線使用
        """,
        whatsNew: """
        【版本 1.0】

        首次發布
        • 拍照識別物品英文名稱
        • 本地 AI 離線識別
        • 單詞本收藏功能
        • 語音發音
        """,
        keywords: keywords,
        marketingURL: marketingURL,
        supportURL: supportURL,
        privacyPolicyURL: privacyPolicyURL
    )

    // MARK: - English
    static let english = LocalizationData(
        name: "WordLens",
        subtitle: "Learn English by Taking Photos",
        description: """
        WordLens is an innovative English vocabulary learning app that helps you learn English words by photographing objects around you.

        【Key Features】

        📷 Photo Recognition
        Take a photo of any object and AI instantly identifies it, providing English name, pronunciation, and Chinese meaning.

        🎯 Object-First Recognition
        Designed specifically for recognizing real-world objects, filtering out background text to focus on learning common items.

        📚 Local Offline Model
        Uses Qwen3-VL-2B local AI model - no internet required, privacy protected.

        📝 Word Book
        Save your learning progress and review anytime.

        🔊 Pronunciation
        Tap to hear standard American pronunciation.

        【Use Cases】

        • Learning everyday object names in English
        • Quick lookup when traveling abroad
        • English language education for beginners
        • Expanding vocabulary

        【Supported Devices】

        Requires iPhone 15 Pro, iPhone 15 Pro Max, iPhone 16 Pro, iPhone 16 Pro Max, the iPhone 17 family, or later iPhone models (iOS 17+).

        ~1.6GB model download, works offline
        """,
        whatsNew: """
        【Version 1.0】

        Initial Release
        • Photo recognition for object English names
        • Local AI offline recognition
        • Word book collection feature
        • Pronunciation audio
        """,
        keywords: "English learning,vocabulary,photo translation,dictionary,word book,learn English,AI recognition,language learning",
        marketingURL: marketingURL,
        supportURL: supportURL,
        privacyPolicyURL: privacyPolicyURL
    )
}

// MARK: - Supporting Types

struct LocalizationContent {
    let locale: String
    let content: LocalizationData
}

struct LocalizationData {
    let name: String
    let subtitle: String
    let description: String
    let whatsNew: String
    let keywords: String
    let marketingURL: String?
    let supportURL: String?
    let privacyPolicyURL: String?
}
