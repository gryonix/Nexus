import SwiftUI
import VPNTunnel
import WidgetKit

/// The widgets' colours, read from the app's chosen style
enum WidgetPalette {
    static var style: WidgetStyle { WidgetStyleStore().read() }

    static func accent(_ name: String) -> Color {
        switch name {
        case "Red": return .red
        case "Orange": return .orange
        case "Yellow": return .yellow
        case "Green": return .green
        case "Teal": return .teal
        case "Purple": return .purple
        case "Pink": return .pink
        case "Graphite": return .gray
        case "Black": return Color(white: 0.25)
        case "Indigo": return .indigo
        case "Brown": return .brown
        default: return .blue
        }
    }

    static var accent: Color { accent(style.accent) }

    /// Green, orange or red for a load percentage
    static func load(_ percent: Double?) -> Color {
        ServerMetricsPresentation.tint(percent)
    }
}

/// The widget's backdrop for the chosen style
struct WidgetBackdrop: View {
    let style: WidgetStyle

    var body: some View {
        let accent = WidgetPalette.accent(style.accent)
        switch style.background {
        case .tinted:
            LinearGradient(colors: [accent.opacity(0.30), accent.opacity(0.08)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        case .plain:
            Rectangle().fill(.fill.tertiary)
        case .dark:
            ZStack {
                Color(red: 0.07, green: 0.08, blue: 0.11)
                RadialGradient(colors: [accent.opacity(0.55), .clear], center: .topTrailing,
                               startRadius: 4, endRadius: 220)
            }
        }
    }
}

extension View {
    /// The shared backdrop and colour scheme of every widget
    @ViewBuilder
    func gryonixWidget() -> some View {
        let style = WidgetPalette.style
        let styled = containerBackground(for: .widget) { WidgetBackdrop(style: style) }
            .tint(WidgetPalette.accent(style.accent))
        if style.background == .dark {
            styled.environment(\.colorScheme, .dark)
        } else {
            styled
        }
    }
}

/// A row of short capsules, filled to the fraction
struct SegmentBar: View {
    let percent: Double?
    var segments = 16

    var body: some View {
        let filled = Int(((percent ?? 0) / 100 * Double(segments)).rounded())
        HStack(spacing: 2) {
            ForEach(0..<segments, id: \.self) { index in
                Capsule()
                    .fill(index < filled ? AnyShapeStyle(WidgetPalette.load(percent)) : AnyShapeStyle(.quaternary))
                    .frame(height: 4)
            }
        }
        .widgetAccentable()
    }
}

/// One metric: name, number, segmented bar
struct MetricRow: View {
    let name: LocalizedStringKey
    let percent: Double?
    var detail: String?
    var segments = 16

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(name).font(.caption2.weight(.semibold))
                if let detail {
                    Text(verbatim: detail).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 2)
                Text(verbatim: ServerMetricsPresentation.percent(percent))
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .contentTransition(.numericText())
            }
            SegmentBar(percent: percent, segments: segments)
        }
    }
}

/// An icon in a rounded square, then a title
struct WidgetHeader: View {
    let symbol: String
    let title: String
    var verdict: FleetPresentation.Verdict?

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(RoundedRectangle(cornerRadius: 6).fill(.tint))
                .widgetAccentable()
            Text(verbatim: title).font(.subheadline.weight(.semibold)).lineLimit(1)
            Spacer(minLength: 2)
            if let verdict {
                Circle().fill(FleetPresentation.tint(verdict)).frame(width: 8, height: 8)
            }
        }
    }
}

/// A big number with its caption, tinted by its verdict
struct StatTile: View {
    let symbol: String
    let value: String
    let caption: LocalizedStringKey
    let verdict: FleetPresentation.Verdict

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Image(systemName: symbol)
                .font(.caption)
                .foregroundStyle(FleetPresentation.tint(verdict))
            Text(verbatim: value)
                .font(.title3.weight(.bold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
            Text(caption).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 12).fill(.background.opacity(0.45)))
    }
}

/// "5 min ago", when the style asks for it
struct UpdatedFooter: View {
    let takenAt: Date?

    var body: some View {
        if WidgetPalette.style.showsUpdated, let takenAt {
            Text(verbatim: ServerMetricsPresentation.age(Date().timeIntervalSince(takenAt)))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

/// What a widget says before the app has shared anything
struct WidgetEmptyState: View {
    let symbol: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: symbol).font(.title3).foregroundStyle(.tint)
            Text(title).font(.subheadline.weight(.semibold))
            Text(message).font(.caption2).foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
