import SwiftUI
struct Account: View {
    @Environment(Store.self) var s
    @State private var deleting = false
    let scenarios = ["Family demo","Guest","Profile unlinked","Verification pending","Empty history","Loyalty off","Claim recorded by clinic","Slot conflict","Booking limit","Popup available","Inbox empty","Failed load"]
    var body: some View {
        List {
            Section(s.company) { if s.signed { ProfileButton(); Text(s.maskedEmail) } else { Button("Masuk dengan email") { s.sheet = .signIn } } }
            if s.signed { Section { NavigationLink("Kelola keluarga",value:Page.family); if s.loyalty { NavigationLink("Ajak teman",value:Page.referral) } } }
            Section { NavigationLink("Privasi",value:Page.privacy); NavigationLink("Hubungi klinik",value:Page.support) }
            if s.signed { Section { Button("Keluar") { s.signed = false; s.epoch = UUID(); s.tab = 0 }; Button("Hapus akun demo",role:.destructive) { deleting = true } } }
            #if DEBUG
            Section("Skenario demo") {
                Menu(s.scenario) { ForEach(scenarios,id:\.self) { mode in Button(mode) { s.reset(mode) } } }
                Button("Reset demo data") { s.popupSeen.removeAll(); s.reset("Family demo") }
                Button("Tepat dua jam sebelum janji") { s.now = PortalDemo.dewiAppointment.slot.startsAt.addingTimeInterval(-7200) }
                Button("Majukan satu detik") { s.now = s.now.addingTimeInterval(1) }
            }
            #endif
        }.navigationTitle("Akun").alert("Hapus akun dan profil?",isPresented:$deleting) { Button("Hapus",role:.destructive) { s.birthDates = [:]; s.notes = [:]; s.profiles = []; s.records = []; s.notices = []; s.signed = false; s.tab = 0; s.epoch = UUID() }; Button("Kembali",role:.cancel) {} } message: { Text("Akun dan profil dihapus dari demo. Rekam pasien tetap tersimpan di klinik.") }
    }
}
struct Family: View {
    @Environment(Store.self) var s
    @State private var removing: PortalProfile?
    var body: some View {
        ForEach(s.profiles) { p in VStack(alignment:.leading,spacing:5) { Text(p.name).font(.headline); Text(p.relationship.label); if let birth = s.birthDates[p.id] { Text(localDate(birth,"d MMM yyyy")) }; switch p.link { case .linked(_,let code): Text("Terhubung · •••"+String(code.suffix(3))); case .pendingClinicReview: Text("Menunggu verifikasi klinik"); case .unlinked: Button("Hubungkan data pasien") { s.selected = p.id; s.epoch = UUID(); s.sheet = .link } } }.swipeActions { if p.relationship != .selfProfile { Button("Hapus",role:.destructive) { removing = p } } } }
        Button("Tambah anggota") { s.sheet = .add }.disabled(s.profiles.count >= 10).navigationTitle("Kelola keluarga")
            .alert("Hapus anggota keluarga?",isPresented:Binding(get:{removing != nil},set:{if !$0 { removing = nil }})) { Button("Hapus",role:.destructive) { if let p = removing { s.birthDates[p.id] = nil; s.profiles.removeAll { $0.id == p.id }; if s.selected == p.id, let first = s.profiles.first { s.choose(first.id) } } }; Button("Kembali",role:.cancel) {} } message: { Text("Rekam pasien tetap tersimpan di klinik.") }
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
            if add { TextField("Nama",text:$name); Picker("Hubungan",selection:$relation) { ForEach([PortalRelationship.child,.parent,.spouse,.sibling,.other],id:\.self) { Text($0.label).tag($0) } }; DatePicker("Tanggal lahir",selection:$birth,in:...s.now,displayedComponents:.date) }
            else { Text(s.profile?.name ?? "") }
            Text("Gunakan NIK fiktif untuk mencocokkan identitas dengan data pasien klinik.")
            SecureField("NIK demo",text:$nik).keyboardType(.numberPad)
            if !add { Picker("Simulasi",selection:$outcome) { ForEach(["Terhubung","Verifikasi email","Tinjauan klinik","Pasien baru"],id:\.self) { Text($0) } }
                if outcome == "Verifikasi email" { Text("Kode demo untuk p•••@example.com: 123456"); TextField("Kode verifikasi",text:$code) }
                if outcome == "Pasien baru" { Picker("Cabang",selection:$branch) { Text("Kemang").tag("Kemang"); Text("Bintaro").tag("Bintaro") } }
            }
            if nik.isEmpty && !add { NavigationLink("Hubungi klinik") { Detail(page:.support) } }
            Button(add ? "Tambah anggota" : "Simpan") {
                if add, s.profiles.count < 10 { let id = UUID(); s.birthDates[id] = birth; s.profiles.append(.init(id:id,name:name,relationship:relation,link:.unlinked)) }
                else if !add { s.updateLink(outcome == "Tinjauan klinik" ? .pendingClinicReview : .linked(patientID:UUID(),mrCode:"DEMO-001")) }
                s.sheet = nil
            }.disabled(add ? name.trimmingCharacters(in:.whitespaces).isEmpty : nik.count != 16 || !nik.allSatisfy(\.isNumber) || (outcome == "Verifikasi email" && code != "123456"))
        }.navigationTitle(add ? "Tambah anggota" : "Hubungkan data pasien").toolbar { Button("Tutup") { s.sheet = nil } }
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
            if step == 0 { TextField("Email demo",text:$email).keyboardType(.emailAddress).textInputAutocapitalization(.never); Button("Lanjut") { step = 1; sent = .now }.disabled(!email.hasSuffix("@example.com")) }
            else if step == 1 {
                Text("Gunakan kode demo 123456."); TextField("Kode verifikasi",text:$code).keyboardType(.numberPad)
                Button("Verifikasi") {
                    if Date.now.timeIntervalSince(sent) >= 300 { error = "Kode kedaluwarsa" }
                    else if code != "123456" { attempts += 1; error = attempts >= 3 ? "Batas percobaan tercapai" : "Kode tidak valid" }
                    else if email != s.accountEmail || s.profiles.isEmpty { step = 2; error = "" }
                    else { finish() }
                }.disabled(attempts >= 3)
                TimelineView(.periodic(from:.now,by:1)) { context in let left = max(0,30-Int(context.date.timeIntervalSince(sent))); Button(left == 0 ? "Kirim ulang" : "Kirim ulang dalam \(left) detik") { sent = .now; attempts = 0; error = ""; code = "" }.disabled(left > 0) }
                Text(error)
            } else { TextField("Nama",text:$name); Toggle("Saya menyetujui penggunaan data demo",isOn:$consent); Button("Masuk") { let p = PortalProfile(id:UUID(),name:name,relationship:.selfProfile,link:.unlinked); s.profiles = [p]; s.selected = p.id; s.records = []; s.notices = []; finish() }.disabled(name.isEmpty || !consent) }
        }.navigationTitle(step == 1 ? "Kode verifikasi" : "Masuk dengan email").toolbar { Button("Tutup") { s.sheet = nil } }
    }
    func finish() { s.accountEmail = email; s.signed = true; s.sheet = nil; s.epoch = UUID() }
}
