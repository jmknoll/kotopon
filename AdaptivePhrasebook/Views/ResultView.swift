import SwiftUI

struct ResultView: View {
    let entry: PhraseEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if !entry.translations.isEmpty {
                translationsSection
            }
            if !entry.breakdown.isEmpty {
                breakdownSection
            }
            if !entry.explanation.isEmpty {
                explanationSection
            }
        }
    }

    private var translationsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Translation")
                .font(.headline)
            ForEach(Array(entry.translations.enumerated()), id: \.offset) { index, translation in
                VStack(alignment: .leading, spacing: 2) {
                    Text(translation)
                        .font(.title2)
                        .textSelection(.enabled)
                    if index == 0 && !entry.breakdown.isEmpty {
                        Text(entry.breakdown.map(\.reading).joined())
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                        Text(entry.breakdown.map(\.romaji).joined(separator: " "))
                            .font(.body)
                            .foregroundStyle(.tertiary)
                            .textSelection(.enabled)
                    }
                }
            }
        }
    }

    private var breakdownSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Breakdown")
                .font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(Array(entry.breakdown.enumerated()), id: \.offset) { _, token in
                        BreakdownTokenView(token: token)
                    }
                }
                .padding(.bottom, 2)
            }
        }
    }

    private var explanationSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Explanation")
                .font(.headline)
            Text(entry.explanation)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }
}

// MARK: - Breakdown token card

struct BreakdownTokenView: View {
    let token: BreakdownItem

    var body: some View {
        VStack(spacing: 3) {
            Text(token.token)
                .font(.title3)
            Text(token.reading)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(token.romaji)
                .font(.caption2)
                .foregroundStyle(.tertiary)
            Divider()
            Text(token.gloss)
                .font(.caption)
                .foregroundStyle(.secondary)
                .italic()
        }
        .multilineTextAlignment(.center)
        .padding(8)
        .background(Color(.tertiarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Preview

#Preview {
    let entry = PhraseEntry(
        query: "I'll be late",
        translations: ["遅れます", "遅刻します"],
        breakdown: [
            BreakdownItem(token: "遅れ", reading: "おくれ", romaji: "okure", gloss: "late"),
            BreakdownItem(token: "ます", reading: "ます", romaji: "masu", gloss: "polite present")
        ],
        explanation: "遅れます is the polite non-past form of 遅れる (to be late). The ます ending marks politeness."
    )
    ScrollView {
        ResultView(entry: entry)
            .padding()
    }
}
