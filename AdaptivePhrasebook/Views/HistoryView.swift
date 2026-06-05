import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \PhraseEntry.timestamp, order: .reverse) private var entries: [PhraseEntry]

    var body: some View {
        List(entries) { entry in
            NavigationLink {
                ScrollView {
                    ResultView(entry: entry)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
                .navigationTitle(entry.query)
                .navigationBarTitleDisplayMode(.inline)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(entry.query)
                        .font(.body)
                    Text(entry.translations.first ?? "")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(relativeLabel(for: entry.timestamp))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 2)
            }
        }
        .navigationTitle("History")
    }
}

private func relativeLabel(for date: Date) -> String {
    let calendar = Calendar.current
    let now = Date.now
    if calendar.isDateInToday(date)     { return "Today" }
    if calendar.isDateInYesterday(date) { return "Yesterday" }
    let days = calendar.dateComponents([.day], from: date, to: now).day ?? 0
    if days < 7  { return "Last week" }
    if days < 30 { return "Last month" }
    return date.formatted(date: .abbreviated, time: .omitted)
}

#Preview {
    NavigationStack {
        HistoryView()
    }
    .modelContainer(for: [PhraseEntry.self, Concept.self], inMemory: true)
}
