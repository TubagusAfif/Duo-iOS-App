import SwiftUI

struct ClinicHighlights: View {
    let items: [CRMContentDTO]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Jelajahi klinik").font(.title2.bold())
                Spacer()
                NavigationLink("Lihat semua", value: Page.browse)
                    .font(.subheadline).frame(minHeight: 44)
            }

            if let banner = items.first(where: { $0.type == .banner }) {
                NavigationLink(value: Page.browse) {
                    ClinicBanner(item: banner)
                }.buttonStyle(.plain)
            }

            let stories = items.filter { $0.type == .article || $0.type == .video }
            if !stories.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 300 : 145))], alignment: .leading, spacing: 10) {
                    ForEach(stories) { story in
                        NavigationLink(value: Page.content(story.id)) {
                            StoryTile(item: story)
                        }.buttonStyle(.plain)
                    }
                }
            }

            if let promo = items.first(where: { $0.type == .promo }) {
                NavigationLink(value: Page.content(promo.id)) {
                    HStack(spacing: 12) {
                        Image(systemName: "ticket").foregroundStyle(Color("DuoBlue"))
                        Text(promo.title).font(.subheadline.weight(.semibold))
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption)
                    }
                    .padding(.horizontal, 14).frame(minHeight: 48)
                    .background(Color("Sky"), in: .rect(cornerRadius: 12))
                }.buttonStyle(.plain)
            }
        }
    }
}

private struct ClinicBanner: View {
    let item: CRMContentDTO
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 10) {
                Text(item.title).font(.title2.weight(.bold))
                if let summary = item.summary {
                    Text(summary).font(.subheadline)
                }
                Image(systemName: "arrow.right").font(.headline).accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !typeSize.isAccessibilitySize {
                ClinicIllustration().frame(width: 96, height: 110).accessibilityHidden(true)
            }
        }
        .padding(18)
        .foregroundStyle(Color(red: 0.06, green: 0.22, blue: 0.20))
        .background(Color(red: 0.80, green: 0.91, blue: 0.86), in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}

// A small clinic facade drawn in normalized coordinates for crisp rendering at any scale.
private struct ClinicIllustration: View {
    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 96, y: size.height / 110)
            let ink = Color(red: 0.09, green: 0.36, blue: 0.34)
            let mint = Color(red: 0.49, green: 0.73, blue: 0.63)
            func block(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color, radius: CGFloat = 0) {
                context.fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: radius), with: .color(color))
            }
            context.fill(Path(ellipseIn: CGRect(x: 4, y: 9, width: 87, height: 88)), with: .color(.white.opacity(0.55)))
            block(57, 55, 32, 43, mint, radius: 3)
            block(15, 35, 49, 63, ink, radius: 4)
            block(23, 42, 33, 23, .white, radius: 3)
            block(37, 46, 5, 15, ink)
            block(32, 51, 15, 5, ink)
            block(28, 73, 22, 25, mint, radius: 2)
            block(38, 73, 2, 25, ink)
            block(69, 62, 12, 10, ink, radius: 1)
            block(69, 77, 12, 10, ink, radius: 1)
            block(7, 97, 86, 3, ink, radius: 1.5)
        }
    }
}

private struct StoryTile: View {
    let item: CRMContentDTO

    var body: some View {
        let isVideo = item.type == .video
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: isVideo ? "play.rectangle.fill" : "book.pages.fill")
                .font(.title2).foregroundStyle(Color("DuoBlue")).accessibilityHidden(true)
            Text(isVideo ? "Video" : "Artikel").font(.caption).foregroundStyle(.secondary)
            Text(item.title).font(.headline)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color("Surface"), in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}
