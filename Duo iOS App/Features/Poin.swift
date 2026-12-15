import SwiftUI

extension Store {
    fileprivate var gifts: [CRMGiftDTO] { (data?.gifts ?? []).filter(\.isActive) }

    fileprivate var claims: [CRMGiftClaimDTO] {
        claimed ? (data?.claims ?? []).filter { $0.patient.id == profile?.linkedPatientID } : []
    }

    fileprivate func stock(_ gift: CRMGiftDTO) -> Int {
        let taken = claims.filter { $0.gift.id == gift.id && $0.status == .claimed }.reduce(0) { $0 + $1.qty }
        return max(0, gift.stock - taken)
    }
}

struct Points: View {
    @Environment(Store.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsTier = false

    var body: some View {
        Deck {
            ProfileButton()
            if store.linked {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Saldo tersedia").font(.subheadline)
                    Text("\(store.balance) poin").font(
                        .system(.largeTitle, design: .serif, weight: .semibold)
                    )
                    .monospacedDigit().contentTransition(reduceMotion ? .identity : .numericText())
                    Divider().overlay(.white.opacity(0.3))
                    Button {
                        withAnimation(reduceMotion ? nil : .spring(duration: 0.3)) { showsTier.toggle() }
                    } label: {
                        HStack {
                            Label("Tingkat \(store.tier)", systemImage: "medal")
                            Spacer()
                            Image(systemName: showsTier ? "chevron.up" : "chevron.down").font(.caption.bold())
                        }.frame(minHeight: 44).contentShape(.rect)
                    }.buttonStyle(.plain).accessibilityValue(showsTier ? "Terbuka" : "Tertutup")
                    if showsTier {
                        Text("\(store.lifetime) poin seumur hidup")
                        if let next = store.data?.tiers.sorted(by: { $0.minPoints < $1.minPoints }).first(
                            where: { $0.minPoints > store.lifetime })
                        {
                            ProgressView(value: Double(store.lifetime), total: Double(next.minPoints))
                                .tint(ClinicStyle.mint).accessibilityLabel("Menuju " + next.name)
                            Text("\(next.minPoints - store.lifetime) poin menuju \(next.name)").font(
                                .subheadline)
                        }
                    }
                }.foregroundStyle(.white).panel(fill: ClinicStyle.ink)
                VStack(alignment: .leading, spacing: 8) {
                    AdaptiveRow {
                        Text("Hadiah").font(ClinicStyle.heading)
                        Spacer(minLength: 0)
                        NavigationLink("Lihat semua", value: Page.gifts).frame(minHeight: 44)
                    }
                    if let gift = store.gifts.first(where: { store.stock($0) > 0 }) {
                        GiftRow(gift: gift)
                    } else {
                        Text("Belum ada hadiah tersedia.").foregroundStyle(.secondary)
                    }
                }
                VStack(spacing: 0) {
                    Divider()
                    RouteRow(title: "Aktivitas poin", icon: "arrow.up.arrow.down", page: .ledger)
                    Divider()
                    RouteRow(title: "Riwayat klaim", icon: "clock", page: .claims)
                }
            } else {
                Gate()
            }
        }.navigationTitle("Poin")
    }
}

struct RewardsDestination: View {
    @Environment(Store.self) private var store
    let page: Page

    var body: some View {
        switch page {
        case .points: Points()
        case .gifts: Gifts()
        case .gift(let id):
            if let gift = store.gifts.first(where: { $0.id == id }) {
                GiftDetail(gift: gift)
            } else {
                EmptyState(title: "Hadiah tidak tersedia", icon: "gift")
            }
        case .ledger: Ledger()
        case .claims:
            Deck {
                if store.claims.isEmpty { EmptyState(title: "Belum ada klaim", icon: "gift") }
                ForEach(store.claims) { claim in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(localDate(claim.claimedAt, "d MMM yyyy") + " · " + claim.clinic.name)
                            .foregroundStyle(.secondary)
                        Text(claim.status == .claimed ? "Diklaim" : "Dibatalkan").font(.headline)
                        RouteRow(
                            title: claim.gift.name, icon: "gift", page: .gift(claim.gift.id),
                            detail: "\(claim.qty) buah · \(claim.totalPoints) poin")
                    }.panel()
                }
            }.navigationTitle("Riwayat klaim")
        default: EmptyState(title: "Halaman tidak tersedia", icon: "gift")
        }
    }
}

private struct GiftRow: View {
    @Environment(Store.self) private var store
    let gift: CRMGiftDTO
    var body: some View {
        RouteRow(
            title: gift.name, icon: "gift", page: .gift(gift.id),
            detail: "\(gift.pointCost) poin" + (store.stock(gift) == 0 ? " · Stok habis" : ""))
    }
}

private struct Gifts: View {
    @Environment(Store.self) private var store
    @State private var affordable = false
    var body: some View {
        let rows = store.gifts.filter {
            !affordable || ($0.pointCost <= store.balance && store.stock($0) > 0)
        }
        Deck {
            Heading(title: "\(store.balance) poin", context: store.profile?.name)
            Toggle("Bisa ditukar sekarang", isOn: $affordable)
            if rows.isEmpty { EmptyState(title: "Belum ada hadiah yang sesuai", icon: "gift") }
            VStack(spacing: 8) {
                ForEach(rows) { gift in
                    GiftRow(gift: gift)
                    Divider()
                }
            }
        }.navigationTitle("Hadiah")
    }
}

private struct GiftDetail: View {
    @Environment(Store.self) private var store
    let gift: CRMGiftDTO
    var body: some View {
        let stock = store.stock(gift)
        Deck {
            Heading(title: gift.name, context: store.company)
            if let description = gift.description { Text(description) }
            VStack(alignment: .leading, spacing: 12) {
                Text("\(gift.pointCost) poin").font(ClinicStyle.display)
                Text(stock == 0 ? "Stok habis" : "Stok tersedia: \(stock)")
                Divider()
                LabeledContent("Saldo", value: "\(store.balance) poin")
                if gift.pointCost > store.balance {
                    Text("Kurang \(gift.pointCost - store.balance) poin").bold()
                } else if stock > 0 {
                    Label(
                        "Tunjukkan hadiah ini kepada petugas klinik untuk menukar poin.",
                        systemImage: "checkmark.circle")
                }
            }.panel()
            RouteRow(title: "Hubungi klinik", icon: "message", page: .support)
        }.navigationTitle("Detail hadiah")
    }
}

private struct Ledger: View {
    @Environment(Store.self) private var store
    var body: some View {
        Deck {
            Heading(title: "\(store.balance) poin", context: "Saldo tersedia")
            if store.isDewi {
                ForEach(store.claims.filter { $0.status == .claimed }) { claim in
                    entry("Klaim hadiah", localDate(claim.claimedAt, "d MMM yyyy"), "−\(claim.totalPoints)")
                }
                ForEach(store.data?.ledger ?? []) { item in
                    entry(
                        item.note ?? "Transaksi poin", civilDate(item.date),
                        (item.direction == .incoming ? "+" : "−") + String(item.points))
                }
            } else if store.lifetime > 0 {
                entry("Tagihan lunas", civilDate(PortalDemo.rakaInvoice.issuedOn), "+\(store.lifetime)")
            } else {
                EmptyState(title: "Belum ada aktivitas", icon: "clock")
            }
        }.navigationTitle("Aktivitas poin")
    }

    private func entry(_ name: String, _ date: String, _ amount: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(date).font(.caption).foregroundStyle(.secondary)
            LabeledContent(name, value: amount).font(.headline).monospacedDigit()
            Divider()
        }
    }
}
