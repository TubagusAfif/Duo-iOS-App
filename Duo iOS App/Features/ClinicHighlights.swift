import SwiftUI

struct ClinicHighlights: View {
    let items: [CRMContentDTO]
    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                AdaptiveRow {
                    Text("Dari klinik").font(ClinicStyle.heading)
                    Spacer(minLength: 0)
                    NavigationLink("Lihat semua", value: Page.browse).frame(minHeight: 44)
                }
                if let banner = items.first(where: { $0.type == .banner }) {
                    NavigationLink(value: Page.content(banner.id)) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(banner.title).font(ClinicStyle.heading)
                            if let summary = banner.summary { Text(summary).font(.subheadline) }
                            Image(systemName: "arrow.right").accessibilityHidden(true)
                        }.foregroundStyle(ClinicStyle.ink).panel(fill: ClinicStyle.mint)
                    }.buttonStyle(ClinicPress())
                }
                ForEach(items.filter { [.promo, .video, .article].contains($0.type) }) { item in
                    RouteRow(
                        title: item.title, icon: item.type.icon, page: .content(item.id),
                        detail: item.type.label)
                    Divider()
                }
            }
        }
    }
}

extension CRMContentType {
    var label: String {
        switch self {
        case .promo: "Promo"
        case .video: "Video"
        case .article: "Artikel"
        case .service: "Layanan"
        case .popup: "Jam layanan"
        case .banner: "Tentang klinik"
        }
    }
    var icon: String {
        switch self {
        case .promo: "ticket"
        case .video: "video"
        case .article: "book"
        case .service: "cross.case"
        case .popup: "clock"
        case .banner: "building.2"
        }
    }
}

struct Browse: View {
    @Environment(Store.self) private var store
    @State private var query = ""
    var body: some View {
        let clinics = (store.loyalty ? ["Kemang", "Bintaro"] : [store.company]).filter { name in
            matches(
                name + " "
                    + (store.loyalty
                        ? doctor(name == "Kemang" ? PortalDemo.sari.id : PortalDemo.maya.id) : ""))
        }
        let results = store.visible.filter {
            matches($0.title + " " + ($0.summary ?? "") + " " + $0.type.label)
        }
        Deck {
            if clinics.isEmpty && results.isEmpty { ContentUnavailableView.search(text: query) }
            if !clinics.isEmpty {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Cabang & dokter").font(ClinicStyle.heading)
                    ForEach(clinics, id: \.self) { name in
                        if store.loyalty {
                            NavigationLink(value: Page.branch(name)) {
                                HStack {
                                    DentistHeader(
                                        id: name == "Kemang" ? PortalDemo.sari.id : PortalDemo.maya.id,
                                        clinic: name == "Kemang"
                                            ? PortalDemo.kemang.id : PortalDemo.bintaro.id)
                                    Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(
                                        .secondary)
                                }.contentShape(.rect)
                            }.buttonStyle(ClinicPress())
                        } else {
                            RouteRow(title: name, icon: "building.2", page: .branch(name))
                        }
                        Divider()
                    }
                }
            }
            if !results.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Layanan & informasi").font(ClinicStyle.heading)
                    ForEach(results) { item in
                        RouteRow(
                            title: item.title, icon: item.type.icon, page: .content(item.id),
                            detail: item.type.label)
                        Divider()
                    }
                }
            }
        }.navigationTitle("Jelajahi klinik").searchable(
            text: $query, prompt: "Cari layanan, cabang, atau dokter")
    }

    private func matches(_ text: String) -> Bool {
        query.isEmpty || text.localizedCaseInsensitiveContains(query)
    }
}

struct BranchDetail: View {
    @Environment(Store.self) private var store
    let name: String
    var body: some View {
        let clinic = name == "Kemang" ? PortalDemo.kemang : PortalDemo.bintaro
        Deck {
            Heading(title: name, context: store.loyalty ? store.company : nil)
            if store.loyalty {
                DentistHeader(
                    id: name == "Kemang" ? PortalDemo.sari.id : PortalDemo.maya.id, clinic: clinic.id)
                Divider()
                Label("Senin–Jumat · 09.00–17.00 WIB", systemImage: "clock")
                if store.linked { BookButton(clinic: clinic.id) } else { Gate() }
            }
            RouteRow(title: "Hubungi klinik", icon: "bubble.left", page: .branchSupport(name))
        }.navigationTitle("Cabang")
    }
}

struct ClinicStory: View {
    @Environment(Store.self) private var store
    let item: CRMContentDTO
    var body: some View {
        Deck {
            Heading(title: item.title, context: store.company)
            if let summary = item.summary { Text(summary).lineSpacing(4) }
            if let price = item.priceFrom {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Kisaran biaya").foregroundStyle(.secondary)
                    Text(item.priceTo.map { rupiah(price) + " – " + rupiah($0) } ?? "Mulai " + rupiah(price))
                        .font(ClinicStyle.heading)
                }.panel()
            }
            if let promo = item.promo, promo.isActive,
                (promo.startDate ?? "") <= localDate(store.now, "yyyy-MM-dd"),
                (promo.endDate ?? "9999") >= localDate(store.now, "yyyy-MM-dd")
            {
                if let code = promo.code { CopyCode(code: code) }
                Text(
                    [promo.startDate, promo.endDate].compactMap { $0.map(civilDate) }.joined(separator: " – ")
                )
            }
            switch item.type {
            case .article, .video:
                if let link = item.link, let url = URL(string: link), url.scheme == "https",
                    let host = url.host(), host != "example.com"
                {
                    Link(item.type == .video ? "Putar video" : "Baca artikel", destination: url)
                } else {
                    Text(
                        item.type == .video
                            ? "Video belum tersedia di demo."
                            : "Demo ini hanya menampilkan ringkasan artikel."
                    )
                    .font(.subheadline).foregroundStyle(.secondary)
                }
                if item.type == .video {
                    RouteRow(title: "Cabang Kemang", icon: "building.2", page: .branch("Kemang"))
                } else if let service = store.visible.first(where: { $0.type == .service }) {
                    RouteRow(title: service.title, icon: "cross.case", page: .content(service.id))
                }
            case .popup, .banner:
                ForEach(["Kemang", "Bintaro"], id: \.self) { name in
                    RouteRow(
                        title: name, icon: "clock", page: .branch(name),
                        detail: "Senin–Jumat · 09.00–17.00 WIB")
                }
            case .service, .promo:
                if store.linked { BookButton() } else { Gate() }
            }
            Divider()
            RouteRow(title: "Hubungi klinik", icon: "bubble.left", page: .support)
        }.navigationTitle(item.type.label)
    }
}

struct Support: View {
    @Environment(Store.self) private var store
    @State var scope = ""
    @State private var contact: CRMContactDTO?
    var body: some View {
        let contacts = (store.data?.contacts ?? []).filter {
            store.loyalty && $0.isActive && (scope.isEmpty || $0.clinic == nil || $0.clinic?.name == scope)
        }
        Deck {
            if store.loyalty {
                Picker("Cabang", selection: $scope) {
                    Text("Semua").tag("")
                    Text("Kemang").tag("Kemang")
                    Text("Bintaro").tag("Bintaro")
                }.pickerStyle(.segmented)
            }
            if contacts.isEmpty {
                EmptyState(title: "Belum ada kontak untuk pilihan ini.", icon: "bubble.left")
                if !scope.isEmpty { Button("Lihat semua kontak") { scope = "" } }
            }
            ForEach(contacts) { entry in
                Button {
                    contact = entry
                } label: {
                    HStack {
                        Label(entry.name, systemImage: "message")
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption)
                    }.frame(minHeight: 44).panel()
                }.buttonStyle(ClinicPress())
            }
        }.navigationTitle("Hubungi klinik")
            .sheet(item: $contact) { entry in
                NavigationStack {
                    Deck {
                        Heading(title: entry.name, context: entry.clinic?.name ?? store.company)
                        Text("+62 •••• " + String(entry.phone.suffix(3)))
                        Text(entry.defaultMessage ?? "Halo, saya ingin bertanya.").textSelection(.enabled)
                            .panel()
                        Text("Pratinjau WhatsApp. Pesan demo tidak dikirim.").foregroundStyle(.secondary)
                    }.navigationTitle("Pesan").toolbar { Button("Tutup") { contact = nil } }
                }.presentationDetents([.medium, .large])
            }
    }
}
