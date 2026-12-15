import SwiftUI

struct Home: View {
    @Environment(Store.self) private var store
    var body: some View {
        Deck {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(store.company).font(.subheadline.weight(.medium)).foregroundStyle(ClinicStyle.accent)
                    Text(
                        store.profile.map { "Halo, " + $0.name.split(separator: " ").prefix(1).joined() }
                            ?? "Selamat datang"
                    )
                    .font(ClinicStyle.display).accessibilityAddTraits(.isHeader)
                }
                Spacer()
                if let profile = store.profile {
                    Button {
                        store.sheet = .profiles
                    } label: {
                        Text(
                            profile.name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init)
                                .joined()
                        )
                        .font(.headline).lineLimit(1).minimumScaleFactor(0.6).frame(width: 48, height: 48)
                        .foregroundStyle(ClinicStyle.ink).background(ClinicStyle.mint, in: .circle)
                    }.accessibilityLabel("Pilih profil, " + profile.name + ", " + profile.relationship.label)
                }
            }
            if store.linked {
                VStack(alignment: .leading, spacing: 12) {
                    if let next = store.upcoming.first {
                        NavigationLink(value: Page.appointment(next.id)) {
                            VisitTicket(visit: next)
                        }.buttonStyle(ClinicPress())
                    } else {
                        Text("Belum ada janji mendatang").foregroundStyle(.secondary)
                    }
                    BookButton()
                }
                if store.loyalty {
                    NavigationLink(value: Page.points) {
                        AdaptiveRow {
                            Label("Poin saya", systemImage: "medal").font(.headline)
                            Spacer(minLength: 0)
                            HStack {
                                Text("\(store.balance) poin").bold()
                                Text(store.tier).foregroundStyle(.secondary)
                                Image(systemName: "chevron.right").font(.caption.bold())
                            }
                        }.frame(minHeight: 48).contentShape(.rect)
                    }.buttonStyle(ClinicPress())
                }
            } else {
                Gate()
            }
            VStack(alignment: .leading, spacing: 0) {
                Divider()
                RouteRow(title: "Klinik & dokter", icon: "stethoscope", page: .browse)
                if store.signed {
                    Divider()
                    RouteRow(title: "Keluarga", icon: "person.2", page: .family)
                }
                if store.linked && store.loyalty {
                    Divider()
                    RouteRow(title: "Hadiah", icon: "gift", page: .gifts)
                }
                Divider()
                RouteRow(title: "Hubungi klinik", icon: "bubble.left.and.bubble.right", page: .support)
            }
            ClinicHighlights(items: store.visible)
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("duo").font(.system(.title2, design: .rounded, weight: .black))
                    .tracking(-1).foregroundStyle(ClinicStyle.accent)
            }
            if store.signed {
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink(value: Page.inbox) {
                        Image(systemName: store.unread > 0 ? "bell.badge" : "bell")
                    }.accessibilityLabel("Notifikasi, \(store.unread) belum dibaca")
                }
            }
        }
        .task {
            if store.scenario == "Popup available",
                let popup = store.visible.first(where: { $0.type == .popup }),
                store.popupSeen.insert(store.company + popup.id.uuidString).inserted
            {
                store.sheet = .popup
            }
        }
    }
}

struct VisitTicket: View {
    @Environment(Store.self) private var store
    let visit: PortalReservation
    var body: some View {
        let date = visit.slot.startsAt
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Janji berikutnya").font(.subheadline.weight(.semibold))
                Spacer()
                Image(systemName: "arrow.up.right").accessibilityHidden(true)
            }.foregroundStyle(ClinicStyle.accent)
            AdaptiveRow {
                Image(visit.slot.doctorID == PortalDemo.sari.id ? "SariPortrait" : "MayaPortrait")
                    .resizable().scaledToFill().frame(width: 76, height: 94)
                    .clipShape(.rect(cornerRadius: 10)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(localDate(date, "EEEE, d MMMM")).font(.subheadline)
                    Text(localDate(date, "HH.mm") + " WIB").font(ClinicStyle.display).monospacedDigit()
                    Text(doctor(visit.slot.doctorID)).font(.subheadline.weight(.medium))
                }
            }
            Rectangle().stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .frame(height: 1).foregroundStyle(.quaternary)
            AdaptiveRow {
                Label(branch(visit.slot.clinicID), systemImage: "mappin.and.ellipse")
                Spacer(minLength: 0)
                Status(value: visit.status(at: store.now).label).foregroundStyle(ClinicStyle.accent)
            }.font(.subheadline)
        }.panel().accessibilityElement(children: .combine)
    }
}
