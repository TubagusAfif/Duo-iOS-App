import SwiftUI

struct Account: View {
    @Environment(Store.self) private var store
    @State private var deleting = false
    @State private var leaving = false
    @State private var resetDemo = false
    private let scenarios = [
        "Family demo", "Guest", "Profile unlinked", "Verification pending", "Empty history", "Loyalty off",
        "Claim recorded by clinic", "Slot conflict", "Booking limit", "Popup available", "Inbox empty",
        "Failed load",
    ]

    var body: some View {
        Deck {
            if store.signed {
                VStack(alignment: .leading, spacing: 12) {
                    ProfileButton()
                    Divider()
                    LabeledContent(store.company, value: store.maskedEmail).font(.subheadline)
                }.panel()
            } else {
                Gate()
            }
            VStack(spacing: 0) {
                if store.signed {
                    RouteRow(title: "Kelola keluarga", icon: "person.2", page: .family)
                    Divider()
                    if store.loyalty {
                        RouteRow(title: "Ajak teman", icon: "person.badge.plus", page: .referral)
                        Divider()
                    }
                }
                RouteRow(title: "Privasi", icon: "lock", page: .privacy)
                Divider()
                RouteRow(title: "Hubungi klinik", icon: "message", page: .support)
            }
            if store.signed {
                Button("Keluar") { leaving = true }.frame(minHeight: 44)
                    .confirmationDialog(
                        "Keluar dari akun ini?", isPresented: $leaving, titleVisibility: .visible
                    ) {
                        Button("Keluar", role: .destructive) { logout() }
                        Button("Kembali", role: .cancel) {}
                    }
                Button("Hapus akun demo", role: .destructive) { deleting = true }.frame(minHeight: 44)
                    .alert("Hapus akun dan profil?", isPresented: $deleting) {
                        Button("Hapus", role: .destructive) {
                            store.birthDates = [:]
                            store.notes = [:]
                            store.profiles = []
                            store.records = []
                            store.notices = []
                            logout()
                        }
                        Button("Kembali", role: .cancel) {}
                    } message: {
                        Text("Akun dan profil dihapus dari demo. Rekam pasien tetap tersimpan di klinik.")
                    }
            }
            #if DEBUG
                DisclosureGroup("Skenario demo") {
                    VStack(alignment: .leading, spacing: 12) {
                        Menu(store.scenario) {
                            ForEach(scenarios, id: \.self) { mode in Button(mode) { store.reset(mode) } }
                        }.frame(minHeight: 44)
                        Text(localDate(store.now, "d MMM yyyy · HH.mm.ss") + " WIB").monospacedDigit()
                        Button("Tepat dua jam sebelum janji") {
                            store.now = PortalDemo.dewiAppointment.slot.startsAt.addingTimeInterval(-7200)
                        }.frame(minHeight: 44)
                        Button("Majukan satu detik") { store.now = store.now.addingTimeInterval(1) }.frame(
                            minHeight: 44)
                        Button("Reset demo data", role: .destructive) { resetDemo = true }.frame(
                            minHeight: 44
                        )
                        .alert("Reset data demo?", isPresented: $resetDemo) {
                            Button("Reset", role: .destructive) {
                                store.popupSeen.removeAll()
                                store.reset("Family demo")
                            }
                            Button("Kembali", role: .cancel) {}
                        }
                    }
                }
            #endif
        }.navigationTitle("Akun")
    }

    private func logout() {
        store.signed = false
        store.success = false
        store.epoch = UUID()
        store.tab = 0
    }
}

struct Family: View {
    @Environment(Store.self) private var store
    var body: some View {
        Deck {
            VStack(spacing: 8) {
                ForEach(store.profiles) { member in
                    RouteRow(
                        title: member.name,
                        icon: member.id == store.selected ? "checkmark.circle.fill" : "person",
                        page: .member(member.id),
                        detail: member.relationship.label + (member.id == store.selected ? " · Aktif" : ""))
                    Divider()
                }
            }
            if store.profiles.count < 10 {
                Button {
                    store.sheet = .add
                } label: {
                    Label("Tambah anggota", systemImage: "person.badge.plus").primaryAction()
                }.buttonStyle(ClinicPress())
            } else {
                Text("Batas sepuluh profil tercapai.")
            }
        }.navigationTitle("Kelola keluarga")
    }
}

struct MemberDetail: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var removing = false
    let member: PortalProfile

    var body: some View {
        Deck {
            Heading(title: member.name, context: member.relationship.label)
            if let birth = store.birthDates[member.id] {
                LabeledContent("Tanggal lahir", value: localDate(birth, "d MMMM yyyy"))
            }
            switch member.link {
            case .linked(_, let code):
                Label("Terhubung · •••" + String(code.suffix(3)), systemImage: "checkmark.shield")
            case .pendingClinicReview:
                Label("Menunggu verifikasi klinik", systemImage: "clock")
                RouteRow(title: "Hubungi klinik", icon: "message", page: .support)
            case .unlinked:
                Button("Hubungkan data pasien") {
                    store.choose(member.id)
                    store.sheet = .link
                }.frame(minHeight: 44)
            }
            Divider()
            if member.id != store.selected {
                Button {
                    store.choose(member.id)
                } label: {
                    Text("Gunakan profil").primaryAction()
                }.buttonStyle(ClinicPress())
            } else {
                Label("Profil aktif", systemImage: "checkmark.circle.fill").foregroundStyle(
                    ClinicStyle.accent)
            }
            if member.relationship != .selfProfile {
                Button("Hapus anggota", role: .destructive) { removing = true }.frame(minHeight: 44)
            }
        }.navigationTitle("Profil keluarga")
            .alert("Hapus anggota keluarga?", isPresented: $removing) {
                Button("Kembali", role: .cancel) {}
                Button("Hapus", role: .destructive) {
                    store.birthDates[member.id] = nil
                    store.profiles.removeAll { $0.id == member.id }
                    if store.selected == member.id, let first = store.profiles.first {
                        store.choose(first.id)
                    } else {
                        dismiss()
                    }
                }
            } message: {
                Text("Rekam pasien tetap tersimpan di klinik.")
            }
    }
}

struct Identity: View {
    @Environment(Store.self) var s
    let add: Bool
    @State private var name = ""
    @State private var nik = ""
    @State private var relation = PortalRelationship.child
    @State private var birth = PortalDemo.now
    @State private var outcome = "Terhubung"
    @State private var code = ""
    @State private var branch = "Kemang"
    var body: some View {
        Form {
            if add {
                TextField("Nama", text: $name)
                Picker("Hubungan", selection: $relation) {
                    ForEach([PortalRelationship.child, .parent, .spouse, .sibling, .other], id: \.self) {
                        Text($0.label).tag($0)
                    }
                }
                DatePicker("Tanggal lahir", selection: $birth, in: ...s.now, displayedComponents: .date)
            } else {
                Text(s.profile?.name ?? "")
                Text("Masukkan 16 digit NIK fiktif untuk simulasi.")
                SecureField("NIK demo", text: $nik).keyboardType(.numberPad)
                Picker("Simulasi", selection: $outcome) {
                    ForEach(["Terhubung", "Verifikasi email", "Tinjauan klinik", "Pasien baru"], id: \.self) {
                        Text($0)
                    }
                }
                if outcome == "Verifikasi email" {
                    Text("Kode demo untuk p•••@example.com: 123456")
                    TextField("Kode verifikasi", text: $code)
                }
                if outcome == "Pasien baru" {
                    Picker("Cabang", selection: $branch) {
                        Text("Kemang").tag("Kemang")
                        Text("Bintaro").tag("Bintaro")
                    }
                }
            }
            if nik.isEmpty && !add { NavigationLink("Hubungi klinik") { Detail(page: .support) } }
            Button(add ? "Tambah anggota" : "Simpan") {
                if add, s.profiles.count < 10 {
                    let id = UUID()
                    s.birthDates[id] = birth
                    s.profiles.append(.init(id: id, name: name, relationship: relation, link: .unlinked))
                } else if !add {
                    s.updateLink(
                        outcome == "Tinjauan klinik"
                            ? .pendingClinicReview : .linked(patientID: UUID(), mrCode: "DEMO-001"))
                }
                s.sheet = nil
            }.disabled(
                add
                    ? name.trimmingCharacters(in: .whitespaces).isEmpty
                    : nik.count != 16 || !nik.allSatisfy(\.isNumber)
                        || (outcome == "Verifikasi email" && code != "123456"))
        }.navigationTitle(add ? "Tambah anggota" : "Hubungkan data pasien").toolbar {
            Button("Tutup") { s.sheet = nil }
        }
    }
}
struct SignIn: View {
    @Environment(Store.self) var s
    @State private var email = "dewi@example.com"
    @State private var code = ""
    @State private var step = 0
    @State private var name = ""
    @State private var consent = false
    @State private var attempts = 0
    @State private var sent = Date.now
    @State private var error = ""
    var body: some View {
        Form {
            Text(s.company)
            if step == 0 {
                TextField("Email demo", text: $email).keyboardType(.emailAddress).textInputAutocapitalization(
                    .never)
                if !email.hasSuffix("@example.com") {
                    Text("Gunakan alamat email demo yang berakhiran @example.com.")
                }
                Button("Lanjut") {
                    step = 1
                    sent = .now
                }.disabled(!email.hasSuffix("@example.com"))
            } else if step == 1 {
                Text("Gunakan kode demo 123456.")
                TextField("Kode verifikasi", text: $code).keyboardType(.numberPad)
                Button("Verifikasi") {
                    if Date.now.timeIntervalSince(sent) >= 300 {
                        error = "Kode kedaluwarsa"
                    } else if code != "123456" {
                        attempts += 1
                        error = attempts >= 3 ? "Batas percobaan tercapai" : "Kode tidak valid"
                    } else if email != s.accountEmail || s.profiles.isEmpty {
                        step = 2
                        error = ""
                    } else {
                        finish()
                    }
                }.disabled(attempts >= 3)
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    let left = max(0, 30 - Int(context.date.timeIntervalSince(sent)))
                    Button(left == 0 ? "Kirim ulang" : "Kirim ulang dalam \(left) detik") {
                        sent = .now
                        attempts = 0
                        error = ""
                        code = ""
                    }.disabled(left > 0)
                }
                Text(error)
            } else {
                TextField("Nama", text: $name)
                Toggle("Saya menyetujui penggunaan data demo", isOn: $consent)
                Button("Masuk") {
                    let p = PortalProfile(id: UUID(), name: name, relationship: .selfProfile, link: .unlinked)
                    s.profiles = [p]
                    s.selected = p.id
                    s.records = []
                    s.notices = []
                    finish()
                }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !consent)
            }
        }.navigationTitle(step == 1 ? "Kode verifikasi" : "Masuk dengan email").toolbar {
            Button("Tutup") { s.sheet = nil }
        }
    }
    func finish() {
        s.accountEmail = email
        s.signed = true
        s.sheet = nil
        s.epoch = UUID()
    }
}
