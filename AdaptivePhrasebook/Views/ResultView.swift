import SwiftUI

struct ResultView: View {
    let response: TranslationResponse

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if !response.translations.isEmpty {
                translationsSection
            }
            if !response.breakdown.isEmpty {
                breakdownSection
            }
            if !response.explanation.isEmpty {
                explanationSection
            }
        }
    }

    private var translationsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Translation")
                .font(.headline)
            ForEach(response.translations, id: \.self) { translation in
                Text(translation)
                    .font(.title2)
                    .textSelection(.enabled)
            }
        }
    }

    private var breakdownSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Breakdown")
                .font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(Array(response.breakdown.enumerated()), id: \.offset) { _, token in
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
            Text(response.explanation)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
    }
}

// MARK: - Breakdown token card

struct BreakdownTokenView: View {
    let token: TranslationResponse.BreakdownToken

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
    let sample = TranslationResponse(
        translations: ["遅れます", "遅刻します"],
        breakdown: [
            TranslationResponse.BreakdownToken(token: "遅れ", reading: "おくれ", romaji: "okure", gloss: "late"),
            TranslationResponse.BreakdownToken(token: "ます", reading: "ます", romaji: "masu", gloss: "polite present")
        ],
        explanation: "遅れます is the polite non-past form of 遅れる (to be late). The ます ending marks politeness.",
        newConcepts: ["polite present tense", "masu form"]
    )
    ScrollView {
        ResultView(response: sample)
            .padding()
    }
}
