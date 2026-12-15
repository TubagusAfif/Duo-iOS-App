import SwiftUI
struct Home: View {
    @Environment(Store.self) var s
    var body: some View {
        Deck() {
            VStack(alignment:.leading,spacing:12) {
                Text(s.profile.map { "Halo, " + String($0.name.split(separator:" ").first ?? "") } ?? "Selamat datang").font(ClinicStyle.display)
                if s.signed { ProfileButton() } else { Button("Masuk") { s.sheet = .signIn } }
            }
            if s.linked {
                VStack(alignment:.leading,spacing:12) {
                    if let appointment = s.upcoming.first {
                        NavigationLink(value: Page.appointment(appointment.id)) {
                            NextVisit(appointment: appointment)
                        }
                        .buttonStyle(.plain)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Janji berikutnya").font(.subheadline.weight(.semibold))
                            Text("Belum ada janji mendatang").foregroundStyle(.secondary)
                        }.panel()
                    }
                    BookButton()
                }
                if s.loyalty {
                    Button { s.tab = 2 } label: {
                        HStack { Image(systemName:"gift.fill").font(.title2).padding(12).background(Color("Sky"),in:.circle); VStack(alignment:.leading) { Text("Poin & hadiah").font(.subheadline); Text("\(s.balance) poin").font(.title2.bold()) }; Spacer(); Text(s.tier).font(.caption.bold()); Image(systemName:"chevron.right").font(.caption) }.padding(.vertical, 8).overlay(alignment: .bottom) { Divider() }
                    }.buttonStyle(.plain)
                }
            } else if s.signed { Gate().panel() }
            ClinicShortcuts()
            ClinicHighlights(items: s.visible)

        }
        .toolbar {
            ToolbarItem(placement:.topBarLeading) { HStack(spacing:8) { Text("duo").font(.title3.weight(.black)).foregroundStyle(Color("Lagoon")); Divider().frame(height:16); Text(s.company).font(.subheadline.bold()) } }
            if s.signed { ToolbarItem(placement:.primaryAction) { NavigationLink(value:Page.inbox) { Image(systemName:s.unread > 0 ? "bell.badge" : "bell") }.accessibilityLabel("Notifikasi, \(s.unread) belum dibaca") } }
        }
        .task { if s.scenario == "Popup available", let c = s.visible.first(where: { $0.type == .popup }), s.popupSeen.insert(s.company+c.id.uuidString).inserted { s.sheet = .popup } }
    }
}
struct VisitCard: View {
    let r: PortalReservation
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(Store.self) var s
    var body: some View {
        VStack(alignment:.leading,spacing:14) {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment:.leading,spacing:12)) : AnyLayout(HStackLayout(spacing:14))
            layout {
                VStack(spacing:0) { Text(localDate(r.slot.startsAt,"MMM").uppercased()).font(.caption.bold()); Text(localDate(r.slot.startsAt,"dd")).font(.largeTitle.bold()) }.padding(10).background(Color("Sky"),in:.rect(cornerRadius:12)).foregroundStyle(Color("Lagoon")).accessibilityHidden(true)
                VStack(alignment:.leading,spacing:4) { Text(localDate(r.slot.startsAt,"EEE, dd MMM yyyy")).font(.headline); Text(localDate(r.slot.startsAt,"HH.mm")+" WIB").monospacedDigit() }.accessibilityLabel(localDate(r.slot.startsAt,"EEEE, d MMMM yyyy, HH.mm")+" WIB")
            }
            Divider()
            Label(doctor(r.slot.doctorID),systemImage:"stethoscope")
            Label(branch(r.slot.clinicID),systemImage:"mappin.and.ellipse")
            Status(value:r.status(at:s.now).label)
        }
    }
}

private struct NextVisit: View {
    @Environment(Store.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    let appointment: PortalReservation

    var body: some View {
        let date = appointment.slot.startsAt
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 14))
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Janji berikutnya").font(.headline)
                Spacer()
                Image(systemName: "chevron.right").font(.caption.bold()).accessibilityHidden(true)
            }
            layout {
                VStack(spacing: 0) {
                    Text(localDate(date, "MMM").uppercased()).font(.caption.bold())
                    Text(localDate(date, "dd")).font(.system(.largeTitle, design: .serif)).scaleEffect(1.16).monospacedDigit()
                }
                .padding(.trailing, 8)
                .foregroundStyle(ClinicStyle.mint)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(doctor(appointment.slot.doctorID)).font(.headline)
                    Text(localDate(date, "EEEE, d MMM yyyy")).font(.subheadline)
                    Text(localDate(date, "HH.mm") + " WIB").font(.title2.bold()).monospacedDigit()
                }.accessibilityLabel(doctor(appointment.slot.doctorID) + ", " + localDate(date, "EEEE, d MMMM yyyy, HH.mm") + " WIB")
            }
            Divider()
            ViewThatFits(in: .horizontal) {
                HStack {
                    Label(branch(appointment.slot.clinicID), systemImage: "mappin.and.ellipse")
                    Spacer()
                    Label(appointment.status(at: store.now).label, systemImage: "clock").font(.caption)
                }.fixedSize(horizontal: true, vertical: false)
                VStack(alignment: .leading, spacing: 6) {
                    Label(branch(appointment.slot.clinicID), systemImage: "mappin.and.ellipse")
                    Label(appointment.status(at: store.now).label, systemImage: "clock").font(.caption)
                }
            }.font(.subheadline)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .background(ClinicStyle.ink, in: .rect(cornerRadius: ClinicStyle.radius))
        .shadow(color: ClinicStyle.ink.opacity(0.14), radius: 5, y: 3)
        .contentShape(.rect)
    }
}

private struct ClinicShortcuts: View {
    @Environment(Store.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 140 : 70))], spacing: 12) {
            shortcut("Klinik", symbol: "cross.case.fill", page: .browse)
            if store.signed {
                shortcut("Keluarga", symbol: "person.2.fill", page: .family)
            }
            if store.loyalty && store.linked {
                shortcut("Hadiah", symbol: "gift.fill", page: .gifts)
            }
            shortcut("Kontak", symbol: "bubble.left.and.bubble.right.fill", page: .support)
        }
    }

    private func shortcut(_ title: LocalizedStringKey, symbol: String, page: Page) -> some View {
        NavigationLink(value: page) {
            VStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .foregroundStyle(Color("Lagoon"))
                    .accessibilityHidden(true)
                Text(title).font(.subheadline)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }.buttonStyle(.plain)
    }
}
