import SwiftUI

enum ClinicStyle {
    static let gap: CGFloat = 16
    static let sectionGap: CGFloat = 24
    static let radius: CGFloat = 16
    static let ink = Color(red: 0.045, green: 0.24, blue: 0.22)
    static let mint = Color(red: 0.77, green: 0.94, blue: 0.83)
    static let accent = Color("Lagoon")
    static let display = Font.system(.title, design: .serif, weight: .semibold)
    static let heading = Font.system(.title3, design: .serif, weight: .semibold)
}

struct ClinicPress: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .opacity(enabled ? (configuration.isPressed ? 0.78 : 1) : 0.45)
            .animation(reduceMotion ? nil : .spring(duration: 0.22), value: configuration.isPressed)
    }
}

extension View {
    func panel(fill: Color = Color("Surface")) -> some View {
        let shape = RoundedRectangle(cornerRadius: ClinicStyle.radius, style: .continuous)
        return padding(ClinicStyle.gap)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: shape)
            .overlay(shape.stroke(.primary.opacity(0.07), lineWidth: 1))
            .shadow(color: ClinicStyle.ink.opacity(0.06), radius: 8, y: 4)
    }

    func primaryAction() -> some View {
        font(.headline).padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(.white)
            .background(ClinicStyle.ink, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.18)))
    }
}

struct AdaptiveRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var size
    @ViewBuilder var content: Content
    var body: some View {
        let layout =
            size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: ClinicStyle.gap))
        layout { content }
    }
}

struct Deck<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ClinicStyle.sectionGap) { content }
                .frame(maxWidth: 640, alignment: .leading)
                .padding(20)
                .frame(maxWidth: .infinity)
        }
        .background(Color("Canvas").ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct Heading: View {
    let title: String
    var context: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let context {
                Text(context).font(.subheadline.weight(.medium)).foregroundStyle(ClinicStyle.accent)
            }
            Text(title).font(ClinicStyle.display).accessibilityAddTraits(.isHeader)
        }
    }
}

struct RouteRow: View {
    let title: String
    let icon: String
    let page: Page
    var detail: String?
    var body: some View {
        NavigationLink(value: page) {
            HStack(spacing: 12) {
                Image(systemName: icon).frame(width: 24).foregroundStyle(ClinicStyle.accent)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.body.weight(.medium))
                    if let detail { Text(detail).font(.subheadline).foregroundStyle(.secondary) }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
            }
            .padding(.vertical, 8).frame(minHeight: 52).contentShape(.rect)
            .accessibilityElement(children: .combine)
        }.buttonStyle(ClinicPress())
    }
}

struct EmptyState: View {
    let title: String
    let icon: String
    var body: some View {
        ContentUnavailableView { Label(title, systemImage: icon).font(.headline) }
    }
}

struct CopyCode: View {
    let code: String
    @State private var copied = false
    var body: some View {
        AdaptiveRow {
            Text(code).font(.system(.title2, design: .monospaced, weight: .semibold))
            Spacer(minLength: 0)
            Button {
                UIPasteboard.general.string = code
                copied = true
            } label: {
                Label(copied ? "Disalin" : "Salin kode", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .frame(minHeight: 44)
            }.sensoryFeedback(.success, trigger: copied)
        }.panel()
    }
}
