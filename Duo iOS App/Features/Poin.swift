import SwiftUI

struct Points: View {
    @Environment(Store.self) private var store
    @State private var showsTier = false

    var body: some View {
        Deck {
            ProfileButton()
            if store.linked {
                VStack(alignment: .leading, spacing: 12) {
                    Label("Saldo tersedia", systemImage: "gift").font(.subheadline)
                    Text("\(store.balance) poin").font(.largeTitle.bold()).monospacedDigit()
                    Divider()
                    DisclosureGroup(isExpanded: $showsTier) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("\(store.lifetime) poin seumur hidup")
                            if let next = store.data?.tiers.sorted(by: { $0.minPoints < $1.minPoints }).first(where: { $0.minPoints > store.lifetime }) {
                                ProgressView(value: Double(store.lifetime), total: Double(next.minPoints))
                                Text("\(next.minPoints - store.lifetime) poin menuju \(next.name)")
                            }
                        }.font(.subheadline).padding(.vertical, 8)
                    } label: {
                        Label("Tingkat \(store.tier)", systemImage: "medal").font(.headline).frame(minHeight: 44)
                    }
                }.panel()
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Hadiah").font(.title2.bold())
                        Spacer()
                        NavigationLink("Lihat hadiah", value: Page.gifts).font(.subheadline)
                    }
                    if let gift = store.data?.gifts.first(where: { $0.isActive }) {
                        NavigationLink(value: Page.gift(gift.id)) {
                            HStack(spacing: 12) {
                                Image(systemName: "gift.fill").padding(12).background(Color("Sky"), in: .circle)
                                VStack(alignment: .leading) {
                                    Text(gift.name).font(.headline)
                                    Text("\(gift.pointCost) poin").font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption)
                            }.panel()
                        }.buttonStyle(.plain)
                    }
                }
                VStack(spacing: 0) {
                    activityLink("Aktivitas poin", icon: "arrow.up.arrow.down", page: .ledger)
                    Divider()
                    activityLink("Riwayat klaim", icon: "clock", page: .claims)
                }.panel()
            } else { Gate() }
        }.navigationTitle("Poin")
    }

    private func activityLink(_ title: LocalizedStringKey, icon: String, page: Page) -> some View {
        NavigationLink(value: page) {
            HStack {
                Label(title, systemImage: icon)
                Spacer()
                Image(systemName: "chevron.right").font(.caption)
            }.frame(minHeight: 44).contentShape(.rect)
        }.buttonStyle(.plain)
    }
}
