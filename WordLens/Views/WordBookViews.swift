import SwiftUI
import UIKit

struct WordBookViewEN: View {
    @EnvironmentObject private var wordBook: WordBookStore
    @State private var searchText = ""
    @State private var sortOption: WordBookSortOption = .recent
    @State private var deleteError: String?

    private var visibleEntries: [WordEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = query.isEmpty
            ? wordBook.entries
            : wordBook.entries.filter {
                $0.english.localizedCaseInsensitiveContains(query)
                    || $0.chinese.localizedCaseInsensitiveContains(query)
            }

        switch sortOption {
        case .recent:
            return filtered.sorted { $0.createdAt > $1.createdAt }
        case .alphabetical:
            return filtered.sorted {
                $0.english.localizedCaseInsensitiveCompare($1.english) == .orderedAscending
            }
        case .due:
            return filtered.sorted { $0.nextReviewDate < $1.nextReviewDate }
        }
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    WordBookStatView(value: "\(wordBook.entries.count)", title: "Total")
                    WordBookStatView(value: "\(wordBook.dueCount)", title: "Due")
                    WordBookStatView(
                        value: "\(wordBook.entries.filter { $0.reviewCount > 0 }.count)",
                        title: "Studied")
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                .listRowBackground(Color.clear)
            }

            Section {
                NavigationLink {
                    ReviewViewEN()
                } label: {
                    Label(
                        wordBook.dueCount == 0
                            ? "Review session"
                            : "Review \(wordBook.dueCount) due words",
                        systemImage: "rectangle.and.pencil.and.ellipsis")
                }
                .disabled(wordBook.dueCount == 0)
            }

            if visibleEntries.isEmpty {
                ContentUnavailableView {
                    Label(
                        searchText.isEmpty ? "No Saved Words" : "No Matching Words",
                        systemImage: searchText.isEmpty ? "books.vertical" : "magnifyingglass")
                } description: {
                    Text(searchText.isEmpty
                        ? "Words saved from photo recognition will appear here."
                        : "Try another English word or Chinese meaning.")
                }
                .listRowBackground(Color.clear)
            } else {
                Section("Words") {
                    ForEach(visibleEntries) { entry in
                        NavigationLink {
                            WordDetailViewEN(entryID: entry.id)
                        } label: {
                            WordBookRowEN(entry: entry)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                if !wordBook.delete(entry) {
                                    deleteError = wordBook.lastError ?? "Unable to delete this word"
                                }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Word Book")
        .searchable(text: $searchText, prompt: "Search words")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Sort", selection: $sortOption) {
                        ForEach(WordBookSortOption.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }
                .accessibilityLabel("Sort words")
            }
        }
        .alert("Unable to delete", isPresented: Binding(
            get: { deleteError != nil },
            set: { if !$0 { deleteError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteError ?? "Please try again")
        }
    }
}

private enum WordBookSortOption: String, CaseIterable, Identifiable {
    case recent
    case alphabetical
    case due

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recent: return "Recently added"
        case .alphabetical: return "A-Z"
        case .due: return "Review due"
        }
    }
}

private struct WordBookStatView: View {
    let value: String
    let title: String

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.title3.weight(.semibold))
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct WordBookRowEN: View {
    let entry: WordEntry
    @EnvironmentObject private var wordBook: WordBookStore

    var body: some View {
        HStack(spacing: 12) {
            if let url = wordBook.imageURL(for: entry),
               let image = UIImage(contentsOfFile: url.path) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 58, height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                Image(systemName: "photo")
                    .font(.title3)
                    .foregroundStyle(.teal)
                    .frame(width: 58, height: 58)
                    .background(Color.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.english)
                    .font(.headline)
                Text(entry.chinese)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                reviewStatusView(for: entry)
            }
            Spacer(minLength: 4)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func reviewStatusView(for entry: WordEntry) -> some View {
        if entry.nextReviewDate <= Date() {
            Text("Due for review")
                .font(.caption)
                .foregroundStyle(.orange)
        } else {
            Text("Next: \(entry.nextReviewDate.formatted(date: .abbreviated, time: .omitted))")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }
}

struct WordDetailViewEN: View {
    @EnvironmentObject private var wordBook: WordBookStore
    @Environment(\.dismiss) private var dismiss
    let entryID: UUID
    @State private var showingDeleteConfirmation = false
    @State private var deleteError: String?

    private var entry: WordEntry? { wordBook.entry(id: entryID) }

    var body: some View {
        Group {
            if let entry {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if let url = wordBook.imageURL(for: entry),
                           let image = UIImage(contentsOfFile: url.path) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity)
                                .frame(maxHeight: 300)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(entry.english)
                                .font(.largeTitle.weight(.bold))
                            Text(entry.chinese)
                                .font(.title3)
                                .foregroundStyle(.secondary)
                            Text(entry.pronunciation)
                                .font(.body.monospaced())
                                .foregroundStyle(.secondary)
                        }

                        Button {
                            SpeechService.shared.speak(entry.english)
                        } label: {
                            Label("Play pronunciation", systemImage: "speaker.wave.2.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.teal)

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Learning progress")
                                .font(.headline)
                            LabeledContent("Reviews", value: "\(entry.reviewCount)")
                            LabeledContent("Correct", value: "\(entry.correctCount)")
                            LabeledContent("Next review", value: reviewDate(entry.nextReviewDate))
                        }
                        .padding(16)
                        .background(.background, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .padding(20)
                }
            } else {
                ContentUnavailableView("Word Not Found", systemImage: "questionmark.folder")
            }
        }
        .navigationTitle(entry?.english ?? "Word")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Image(systemName: "trash")
                }
                .accessibilityLabel("Delete word")
                .disabled(entry == nil)
            }
        }
        .confirmationDialog(
            "Delete this word from your word book?",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible) {
                if let entry {
                    Button("Delete", role: .destructive) {
                        if wordBook.delete(entry) {
                            dismiss()
                        } else {
                            deleteError = wordBook.lastError ?? "Unable to delete this word"
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
        .alert("Unable to delete", isPresented: Binding(
            get: { deleteError != nil },
            set: { if !$0 { deleteError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteError ?? "Please try again")
        }
    }

    private func reviewDate(_ date: Date) -> String {
        if date <= Date() { return "Due now" }
        return date.formatted(date: .abbreviated, time: .shortened)
    }
}

struct ReviewViewEN: View {
    @EnvironmentObject private var wordBook: WordBookStore
    @State private var remainingIDs: [UUID] = []
    @State private var totalCount = 0
    @State private var completedCount = 0
    @State private var revealed = false
    @State private var errorMessage: String?

    private var currentEntry: WordEntry? {
        guard let id = remainingIDs.first else { return nil }
        return wordBook.entry(id: id)
    }

    var body: some View {
        Group {
            if let currentEntry {
                reviewCard(for: currentEntry)
            } else {
                reviewCompleteView
            }
        }
        .padding(20)
        .navigationTitle("Review")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: startSession)
        .alert("Unable to save review", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "Please try again")
        }
    }

    @ViewBuilder
    private func reviewCard(for entry: WordEntry) -> some View {
        VStack(spacing: 20) {
            HStack {
                Text("\(completedCount) of \(totalCount)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                ProgressView(value: Double(completedCount), total: Double(max(totalCount, 1)))
                    .tint(.teal)
                    .frame(width: 130)
            }

            Spacer(minLength: 12)

            if let url = wordBook.imageURL(for: entry),
               let image = UIImage(contentsOfFile: url.path) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(maxHeight: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 56))
                    .foregroundStyle(.teal)
                    .frame(maxWidth: .infinity)
                    .frame(height: 220)
                    .background(Color.teal.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
            }

            if revealed {
                VStack(spacing: 6) {
                    Text(entry.english)
                        .font(.largeTitle.weight(.bold))
                    Text(entry.chinese)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    Text(entry.pronunciation)
                        .font(.body.monospaced())
                        .foregroundStyle(.secondary)
                    Button {
                        SpeechService.shared.speak(entry.english)
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Play pronunciation")
                }

                VStack(spacing: 10) {
                    Text("How well did you remember it?")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 8) {
                        reviewRatingButton("Again", icon: "arrow.counterclockwise", rating: .again, color: .red, entry: entry)
                        reviewRatingButton("Hard", icon: "exclamationmark", rating: .hard, color: .orange, entry: entry)
                        reviewRatingButton("Good", icon: "checkmark", rating: .good, color: .teal, entry: entry)
                        reviewRatingButton("Easy", icon: "bolt.fill", rating: .easy, color: .green, entry: entry)
                    }
                }
            } else {
                VStack(spacing: 14) {
                    Text("What is this?")
                        .font(.title2.weight(.semibold))
                    Button {
                        revealed = true
                    } label: {
                        Label("Reveal answer", systemImage: "eye")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.teal)
                }
            }

            Spacer(minLength: 12)
        }
    }

    private var reviewCompleteView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: totalCount == 0 ? "books.vertical" : "checkmark.circle.fill")
                .font(.system(size: 52))
                .foregroundStyle(.teal)
            Text(totalCount == 0 ? "No Words Due" : "Review Complete")
                .font(.title2.weight(.bold))
            Text(totalCount == 0
                ? "Save some words or come back when a review is due."
                : "You reviewed \(completedCount) words.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            NavigationLink {
                WordBookViewEN()
            } label: {
                Label("Open Word Book", systemImage: "books.vertical")
            }
            .buttonStyle(.bordered)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private func reviewRatingButton(_ title: String, icon: String, rating: ReviewRating,
                                    color: Color, entry: WordEntry) -> some View {
        Button {
            guard wordBook.recordReview(for: entry, rating: rating) else {
                errorMessage = wordBook.lastError ?? "Please try again"
                return
            }
            remainingIDs.removeFirst()
            completedCount += 1
            revealed = false
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                Text(title)
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.bordered)
        .tint(color)
    }

    private func startSession() {
        guard remainingIDs.isEmpty else { return }
        let due = wordBook.dueEntries
        remainingIDs = due.map(\.id)
        totalCount = due.count
        completedCount = 0
        revealed = false
    }
}
