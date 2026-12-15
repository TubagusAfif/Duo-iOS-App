import SwiftUI

struct Detail: View {
    @Environment(Store.self) private var store
    let page: Page

    var body: some View {
        switch page {
        case .appointment(let id):
            if let visit = store.own.first(where: { $0.id == id }) {
                AppointmentDetail(visit: visit)
            } else {
                unavailable
            }
        case .browse: Browse()
        case .branch(let name): BranchDetail(name: name)
        case .support: Support()
        case .branchSupport(let name): Support(scope: name)
        case .content(let id):
            if let item = store.visible.first(where: { $0.id == id }) {
                ClinicStory(item: item)
            } else {
                unavailable
            }
        case .points, .gifts, .gift, .ledger, .claims:
            if store.linked && store.loyalty { RewardsDestination(page: page) } else { unavailable }
        case .visit(let id):
            if let visit = store.visit, visit.id == id { VisitDetail(visit: visit) } else { unavailable }
        case .invoice(let id):
            if let bill = store.invoice, bill.id == id { InvoiceDetail(bill: bill) } else { unavailable }
        case .inbox: Inbox()
        case .notice(let id):
            if store.signed, let notice = store.notices.first(where: { $0.id == id }) {
                NoticeDetail(notice: notice)
            } else {
                unavailable
            }
        case .family: Family()
        case .member(let id):
            if store.signed, let member = store.profiles.first(where: { $0.id == id }) {
                MemberDetail(member: member)
            } else {
                unavailable
            }
        case .privacy:
            Deck {
                Heading(title: "Data di perangkat ini", context: store.company)
                Text("Gunakan identitas fiktif untuk simulasi. Data demo hanya digunakan di perangkat ini.")
                Divider()
                Label("Profil keluarga", systemImage: "person.2").font(.headline)
                Text("Periksa profil aktif sebelum membuat janji atau melihat riwayat.")
                Label("Penghapusan akun", systemImage: "trash").font(.headline)
                Text(
                    "Menghapus akun demo juga menghapus profil dari demo. Rekam pasien tetap tersimpan di klinik."
                )
            }.navigationTitle("Privasi")
        case .referral:
            Deck {
                Heading(title: "Kode undangan", context: store.company)
                CopyCode(code: "DEWI25")
                Status(value: "Menunggu")
                Text(
                    "Poin diberikan setelah teman menghubungkan profil sendiri dan melunasi tagihan pertama.")
                ShareLink(item: "Gunakan kode undangan DEWI25 di " + store.company) {
                    Label("Bagikan kode", systemImage: "square.and.arrow.up").primaryAction()
                }
            }.navigationTitle("Ajak teman")
        }
    }

    private var unavailable: some View {
        EmptyState(title: "Data tidak tersedia untuk profil ini", icon: "doc.questionmark")
    }
}

struct AppointmentDetail: View {
    @Environment(Store.self) private var store
    @State private var confirming = false
    let visit: PortalReservation

    var body: some View {
        let date = visit.slot.startsAt
        let status = visit.status(at: store.now)
        Deck {
            Heading(title: localDate(date, "EEEE, d MMMM yyyy"), context: store.profile?.name)
            VStack(alignment: .leading, spacing: 16) {
                AdaptiveRow {
                    Text(localDate(date, "HH.mm") + " WIB").font(ClinicStyle.heading).monospacedDigit()
                    Spacer(minLength: 0)
                    Status(value: status.label).foregroundStyle(ClinicStyle.accent)
                }
                Divider()
                DentistHeader(id: visit.slot.doctorID, clinic: visit.slot.clinicID)
            }.panel()
            if let note = store.notes[visit.id], !note.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Keluhan").font(.headline)
                    Text(note)
                }
            }
            if case .pending = status { Text("Klinik akan mengonfirmasi jadwal Anda.") }
            if case .rejected(let reason) = status { Text(reason) }
            RouteRow(
                title: "Informasi cabang", icon: "mappin.and.ellipse",
                page: .branch(branch(visit.slot.clinicID)))
            if visit.canCancel(at: store.now) {
                Button("Batalkan janji", role: .destructive) { confirming = true }.frame(minHeight: 44)
            } else if store.open(visit) {
                RouteRow(title: "Hubungi klinik untuk membatalkan janji ini", icon: "message", page: .support)
            } else {
                BookButton(clinic: visit.slot.clinicID)
            }
            #if DEBUG
                if case .pending = status {
                    DisclosureGroup("Simulasi klinik") {
                        Button("Terima permintaan") {
                            store.change(visit.id, .accepted(.confirmed))
                            store.notices.insert(
                                .init(
                                    id: UUID(), profileID: store.selected, title: "Reservasi dikonfirmasi",
                                    body: "Klinik telah mengonfirmasi jadwal Anda.", createdAt: store.now,
                                    readAt: nil, destination: .reservation(visit.id)), at: 0)
                        }.frame(minHeight: 44)
                        Button("Tolak permintaan") {
                            store.change(visit.id, .rejected(reason: "Dokter tidak tersedia pada waktu ini."))
                        }.frame(minHeight: 44)
                    }
                }
            #endif
        }.navigationTitle("Detail janji")
            .alert("Batalkan janji ini?", isPresented: $confirming) {
                Button("Kembali", role: .cancel) {}
                Button("Batalkan janji", role: .destructive) {
                    store.change(visit.id, .cancelled)
                    store.success = false
                }
            } message: {
                Text(doctor(visit.slot.doctorID) + " · " + localDate(date, "d MMM yyyy, HH.mm") + " WIB")
            }
    }
}

struct Inbox: View {
    @Environment(Store.self) private var store
    @State private var onlyUnread = false

    var body: some View {
        let rows = store.notices.filter { !onlyUnread || $0.readAt == nil }
        Deck {
            Toggle("Belum dibaca (\(store.unread))", isOn: $onlyUnread)
            if rows.isEmpty {
                EmptyState(
                    title: onlyUnread ? "Semua sudah dibaca" : "Belum ada notifikasi", icon: "envelope.open")
            }
            ForEach(rows) { notice in
                RouteRow(
                    title: notice.title, icon: notice.readAt == nil ? "envelope.badge" : "envelope.open",
                    page: .notice(notice.id), detail: localDate(notice.createdAt, "d MMM yyyy · HH.mm")
                )
                .accessibilityValue(notice.readAt == nil ? "Belum dibaca" : "Dibaca")
                Divider()
            }
            if store.unread > 0 {
                Button("Tandai semua dibaca") {
                    for index in store.notices.indices where store.notices[index].readAt == nil {
                        store.notices[index].readAt = store.now
                    }
                }.frame(minHeight: 44)
            }
        }.navigationTitle("Notifikasi")
    }
}

struct NoticeDetail: View {
    @Environment(Store.self) private var store
    let notice: PortalNotice
    var body: some View {
        Deck {
            Heading(title: notice.title, context: localDate(notice.createdAt, "d MMMM yyyy · HH.mm") + " WIB")
            Text(notice.body).lineSpacing(4)
            Divider()
            switch notice.destination {
            case .reservation(let id):
                if let record = store.records.first(where: { $0.id == id }),
                    let member = store.profiles.first(where: {
                        $0.id == record.profileID && $0.linkedPatientID != nil
                    })
                {
                    if store.selected == member.id {
                        RouteRow(title: "Lihat janji", icon: "calendar", page: .appointment(id))
                    } else {
                        Button("Lihat janji " + member.name) {
                            store.choose(member.id)
                            store.appointmentToOpen = id
                            store.tab = 1
                        }.frame(minHeight: 44)
                    }
                } else {
                    Text("Janji tidak tersedia.")
                }
            case .gift(let id):
                if store.claimed {
                    RouteRow(title: "Lihat hadiah", icon: "gift", page: .gift(id))
                } else {
                    Button("Pilih profil penerima") { store.sheet = .profiles }
                }
            case nil:
                RouteRow(title: "Jelajahi klinik", icon: "building.2", page: .browse)
            }
        }.navigationTitle("Notifikasi").onAppear {
            if let index = store.notices.firstIndex(where: { $0.id == notice.id && $0.readAt == nil }) {
                store.notices[index].readAt = store.now
            }
        }
    }
}
