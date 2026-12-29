import SwiftUI

struct InfoNote<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: () -> Content

    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            Image(systemName: "info.circle")
                .font(.body)
                .foregroundStyle(.secondary)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("More about this"))
        .sheet(isPresented: $showing) {
            InfoNoteSheet(title: title, content: content)
        }
    }
}

extension InfoNote where Content == Text {
    /// The common case: one sentence or paragraph
    init(_ title: LocalizedStringKey, _ message: LocalizedStringKey) {
        self.title = title
        self.content = { Text(message) }
    }
}

extension View {
    /// Trailing "i" on a single row — `Label("…", …).infoNote("Title", "…")`
    func infoNote(_ title: LocalizedStringKey, _ message: LocalizedStringKey) -> some View {
        HStack {
            self
            Spacer(minLength: 8)
            InfoNote(title, message)
        }
    }

    /// Trailing "i" with composed, multi-part content
    func infoNote<Content: View>(_ title: LocalizedStringKey,
                                 @ViewBuilder content: @escaping () -> Content) -> some View {
        HStack {
            self
            Spacer(minLength: 8)
            InfoNote(title: title, content: content)
        }
    }
}

struct InfoSectionHeader<Content: View>: View {
    let title: LocalizedStringKey
    /// Shown as a small circular arrow left of the "i"
    var refresh: (() async -> Void)?
    var isRefreshing = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
            Spacer()
            if let refresh {
                RefreshButton(label: "Read this again", isBusy: isRefreshing, action: refresh)
            }
            InfoNote(title: title, content: content)
        }
    }
}

extension InfoSectionHeader where Content == Text {
    init(_ title: LocalizedStringKey, note: LocalizedStringKey) {
        self.title = title
        self.content = { Text(note) }
    }
}

extension InfoSectionHeader where Content == InfoNoteText {
    /// A written note: its first sentence leads
    init(_ title: LocalizedStringKey, note: String) {
        self.title = title
        self.content = { InfoNoteText(key: note) }
    }
}

/// The first sentence, the rest on request
struct InfoNoteText: View {
    let key: String
    @State private var expanded = false

    var body: some View {
        let parts = NoteLead.split(UIL10n.string(key))
        VStack(alignment: .leading, spacing: 8) {
            Text(Self.styled(parts.lead))
            if !parts.rest.isEmpty {
                if expanded {
                    Text(Self.styled(parts.rest)).foregroundStyle(.secondary)
                } else {
                    Button("More") { expanded = true }
                        .buttonStyle(.borderless)
                }
            }
        }
    }

    private static func styled(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}

/// Splits a note after its first sentence
enum NoteLead {
    static func split(_ note: String) -> (lead: String, rest: String) {
        let text = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let cut = text.range(of: #"(?<=[.!?。！？])\s+"#, options: .regularExpression) else {
            return (text, "")
        }
        return (String(text[..<cut.lowerBound]),
                String(text[cut.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

extension InfoSectionHeader {
    /// Composed note — `InfoSectionHeader("Agent") { Text(…); if x { Text(…) } }`
    init(_ title: LocalizedStringKey, @ViewBuilder note: @escaping () -> Content) {
        self.title = title
        self.content = note
    }

    /// Composed note with a button that re-reads the section
    init(_ title: LocalizedStringKey, isRefreshing: Bool,
         refresh: @escaping () async -> Void,
         @ViewBuilder note: @escaping () -> Content) {
        self.title = title
        self.refresh = refresh
        self.isRefreshing = isRefreshing
        self.content = note
    }
}

private struct InfoNoteSheet<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: () -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    content()
                }
                .font(.callout)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .screenTitle(Text(title))
            #if os(iOS) || os(tvOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .phoneSheetDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
