import SwiftUI
struct Detail: View {
    @Environment(Store.self) var s
    let page: Page
    @State private var confirm = false
    @State private var scope = ""
    @State private var contact: CRMContactDTO?
    @State private var preview = false
    var body: some View {
        List { content }
            .alert("Batalkan janji ini?",isPresented:$confirm) { Button("Kembali",role:.cancel) {}; Button("Batalkan janji",role:.destructive) { if case let .appointment(id) = page { s.change(id,.cancelled) } } }
            .sheet(item:$contact) { c in NavigationStack { Form { Text(c.clinic?.name ?? s.company); Text("+62 •••• "+String(c.phone.suffix(3))); Text(c.defaultMessage ?? "Halo, saya ingin bertanya."); if preview { Label("Pratinjau WhatsApp · Pesan belum dikirim",systemImage:"bubble.left") } else { Button("Hubungi via WhatsApp") { preview = true } } }.navigationTitle(c.name).toolbar { Button("Tutup") { contact = nil } } } }
    }
    @ViewBuilder var content: some View {
        switch page {
        case .appointment(let id):
            if let r = s.own.first(where:{ $0.id == id }) {
                Section { Text(s.profile?.name ?? ""); VisitCard(r:r)
                    if let note = s.notes[id], !note.isEmpty { LabeledContent("Keluhan",value:note) }; if case .pending = r.status(at:s.now) { Text("Klinik akan mengonfirmasi jadwal Anda.") }
                    if case let .rejected(reason) = r.status { Text(reason) }
                    if r.canCancel(at:s.now) { Button("Batalkan janji",role:.destructive) { confirm = true } }
                    else if s.open(r) { NavigationLink("Hubungi klinik untuk membatalkan janji ini",value:Page.support) }
                }.navigationTitle("Detail janji")
                #if DEBUG
                if case .pending = r.status(at:s.now) { Section("Simulasi klinik") { Button("Terima permintaan") { s.change(id,.accepted(.confirmed)); s.notices.insert(.init(id:UUID(),profileID:s.selected,title:"Reservasi dikonfirmasi",body:"Klinik telah mengonfirmasi jadwal Anda.",createdAt:s.now,readAt:nil,destination:.reservation(id)),at:0) }; Button("Tolak permintaan") { s.change(id,.rejected(reason:"Dokter tidak tersedia pada waktu ini.")) } } }
                #endif
            }
        case .browse:
            Browse().navigationTitle("Jelajahi klinik")
        case .content(let id):
            if let c = s.visible.first(where:{ $0.id == id }) {
                Section { Image(systemName:c.type == .video ? "play.rectangle" : "book.pages").font(.largeTitle); Text(c.summary ?? c.title)
                    if let price = c.priceFrom { Text(c.priceTo.map { rupiah(price)+" – "+rupiah($0) } ?? "Mulai "+rupiah(price)) }
                    if let p = c.promo, p.isActive, (p.startDate ?? "") <= localDate(s.now,"yyyy-MM-dd"), (p.endDate ?? "9999") >= localDate(s.now,"yyyy-MM-dd") { Text(p.code ?? p.name); Text([p.startDate,p.endDate].compactMap{$0}.joined(separator:" – ")) }
                    NavigationLink("Hubungi klinik",value:Page.support)
                }.navigationTitle(c.title)
            }
        case .branch(let name):
            Section { Text(s.company); if s.loyalty { Text(name == "Kemang" ? PortalDemo.sari.name : PortalDemo.maya.name); Text("Dokter gigi umum"); Text("Senin–Jumat · 09.00–17.00 WIB") }; NavigationLink("Hubungi klinik",value:Page.support) }.navigationTitle(name)
        case .support:
            Section { Picker("Cabang",selection:$scope) { Text("Semua klinik").tag(""); if s.loyalty { Text("Kemang").tag("Kemang"); Text("Bintaro").tag("Bintaro") } }
                let rows = (s.data?.contacts ?? []).filter { s.loyalty && $0.isActive && ($0.clinic == nil || $0.clinic?.id == (scope == "Kemang" ? PortalDemo.kemang.id : PortalDemo.bintaro.id) && !scope.isEmpty) }
                if rows.isEmpty { Text("Belum ada kontak untuk pilihan ini.") }
                ForEach(rows) { c in Button(c.name) { preview = false; contact = c } }
            }.navigationTitle("Hubungi klinik")
        case .points: Points()
        case .gifts,.gift,.ledger,.claims: reward
        case .visit(let id):
            if let v = s.visit, v.id == id { Section { Text(s.profile?.name ?? ""); Text(civilDate(v.visitDate)); Text(branch(v.clinicID)); Text(doctor(v.doctorID)) }.navigationTitle("Detail kunjungan"); Section("Perawatan") { ForEach(v.treatments) { t in LabeledContent(t.name,value:t.toothNumber.map { "Gigi "+$0 } ?? "") } } }
        case .invoice(let id):
            if let i = s.invoice, i.id == id { Section { Text(i.number); Text(s.profile?.name ?? ""); Text(civilDate(i.issuedOn)); Text(i.remaining == 0 ? "Lunas" : i.paid == 0 ? "Belum dibayar" : "Dibayar sebagian") }.navigationTitle("Detail tagihan"); Section("Rincian") { ForEach(i.lines) { l in LabeledContent(l.title,value:rupiah(l.amount)) }; if i.discount > 0 { LabeledContent("Diskon",value:rupiah(i.discount)) }; LabeledContent("Total",value:rupiah(i.total)) }; Section("Pembayaran") { ForEach(i.payments) { p in LabeledContent(p.method+" · "+civilDate(p.date),value:rupiah(p.amount)) }; LabeledContent("Sisa tagihan",value:rupiah(i.remaining)) } }
        case .inbox: inbox
        case .notice(let id):
            if s.signed, let n = s.notices.first(where:{ $0.id == id }) {
                Section { Text(n.title).font(.headline); Text(n.body); Text(localDate(n.createdAt,"dd MMM yyyy")) }.navigationTitle("Notifikasi").onAppear { if let i = s.notices.firstIndex(where: { $0.id == id }) { s.notices[i].readAt = s.now } }
                if case let .reservation(rid) = n.destination, let r = s.records.first(where:{$0.id == rid}), let p = s.profiles.first(where:{$0.id == r.profileID && $0.linkedPatientID != nil}) {
                    if s.selected == p.id { NavigationLink("Lihat janji",value:Page.appointment(rid)) } else { Button("Lihat janji "+p.name) { s.choose(p.id); s.appointmentToOpen = rid; s.tab = 1 } }
                }
                if case let .gift(gid) = n.destination, s.claimed { NavigationLink("Lihat hadiah",value:Page.gift(gid)) }
            }
        case .family: Family()
        case .privacy: Section { Text("Data demo hanya digunakan di perangkat ini. Gunakan identitas fiktif untuk simulasi.") }.navigationTitle("Privasi")
        case .referral: Section { Text("DEWI25").font(.title.bold()); Button("Salin kode") { UIPasteboard.general.string = "DEWI25" }; Text("Poin diberikan setelah teman menghubungkan profil sendiri dan melunasi tagihan pertama."); Text("Status: Menunggu") }.navigationTitle("Ajak teman")
        }
    }
    @ViewBuilder var inbox: some View {
        if s.signed { Section { if s.notices.isEmpty { Text("Belum ada notifikasi") } else {
            Button("Tandai semua dibaca") { for i in s.notices.indices { s.notices[i].readAt = s.now } }
            ForEach(s.notices) { n in NavigationLink(value:Page.notice(n.id)) { VStack(alignment:.leading) { Label(n.title,systemImage:n.readAt == nil ? "envelope.badge" : "envelope.open"); Text(n.body).font(.subheadline); Text(localDate(n.createdAt,"dd MMM yyyy")).font(.caption) }.accessibilityValue(n.readAt == nil ? "Belum dibaca" : "Dibaca") } }
        } }.navigationTitle("Notifikasi") }
    }
    @ViewBuilder var reward: some View {
        if s.linked && s.loyalty {
            switch page {
            case .gifts: Section { ForEach((s.data?.gifts ?? []).filter(\.isActive)) { g in NavigationLink(value:Page.gift(g.id)) { Label(g.name+" · \(g.pointCost) poin"+(g.stock == 0 ? " · Stok habis" : ""),systemImage:"gift") } } }.navigationTitle("Hadiah")
            case .gift(let id): if let g = s.data?.gifts.first(where:{$0.id == id && $0.isActive}) { Section { Image(systemName:"gift.fill").font(.largeTitle); Text(g.description ?? g.name); Text("\(g.pointCost) poin"); Text(g.stock == 0 ? "Stok habis" : "Stok tersedia: \(g.stock - (s.claimed && s.data?.claims.first?.gift.id == id ? 1 : 0))"); if g.pointCost > s.balance { Text("Kurang \(g.pointCost-s.balance) poin") }; Text("Tunjukkan hadiah ini kepada petugas klinik") }.navigationTitle(g.name) }
            case .ledger: Section { if s.claimed { LabeledContent("Klaim hadiah · 17 Nov 2026",value:"−150") }; if s.isDewi { ForEach(s.data?.ledger ?? []) { e in LabeledContent(e.note ?? e.date,value:(e.direction == .incoming ? "+" : "−")+String(e.points)); Text(civilDate(e.date)).font(.caption) } } else if s.lifetime > 0 { LabeledContent("Tagihan lunas · 28 Agu 2026",value:"+25") } else { Text("Belum ada aktivitas") } }.navigationTitle("Aktivitas poin")
            default: Section { if s.claimed { ForEach((s.data?.claims ?? []).filter{$0.patient.id == s.profile?.linkedPatientID}) { c in Text(c.gift.name); Text("\(c.qty) buah · \(c.totalPoints) poin · "+c.clinic.name); Text(c.status == .claimed ? "Diklaim" : "Dibatalkan") } } else { Text("Belum ada klaim") } }.navigationTitle("Riwayat klaim")
            }
        }
    }
}
struct Browse: View {
    @Environment(Store.self) var s
    @State private var query = ""
    var body: some View {
        ForEach(["Promo","Artikel & video","Layanan","Klinik & dokter"],id:\.self) { group in
            Section(group) {
                ForEach(s.visible.filter { c in
                    let category = switch c.type { case .promo: "Promo"; case .article,.video: "Artikel & video"; case .service: "Layanan"; default: "Klinik & dokter" }
                    return category == group && (query.isEmpty || c.title.localizedCaseInsensitiveContains(query))
                }) { c in NavigationLink(c.title,value:Page.content(c.id)) }
                if group == "Klinik & dokter" { ForEach(s.loyalty ? ["Kemang","Bintaro"] : [s.company],id:\.self) { b in if query.isEmpty || b.localizedCaseInsensitiveContains(query) { NavigationLink(b,value:Page.branch(b)) } } }
            }
        }.searchable(text:$query,prompt:"Cari layanan atau klinik")
    }
}
