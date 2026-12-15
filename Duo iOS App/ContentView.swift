import SwiftUI

struct ContentView: View {
    @State var store = Store()
    var body: some View {
        @Bindable var s = store
        TabView(selection: $s.tab) {
            Tab("Beranda", systemImage: "house", value: 0) { Root(index: 0) }
            Tab("Janji", systemImage: "calendar", value: 1) { Root(index: 1) }
            if s.loyalty { Tab("Poin", systemImage: "gift", value: 2) { Root(index: 2) } }
            Tab("Riwayat", systemImage: "clock", value: 3) { Root(index: 3) }
            Tab("Akun", systemImage: "person.crop.circle", value: 4) { Root(index: 4) }
        }
        .id(s.epoch)
        .sheet(item: $s.sheet) { item in
            NavigationStack {
                switch item {
                case .booking: Booking()
                case .profiles: Profiles()
                case .signIn: SignIn()
                case .add, .link: Identity(add: item == .add)
                case .popup: VStack { Text("Informasi jam layanan").font(.title); Text("Cek jam buka cabang sebelum berkunjung."); Button("Tutup") { s.sheet = nil } }
                }
            }.presentationDetents(item == .profiles ? [.medium,.large] : [.large])
        }
        .environment(store).environment(\.locale, Locale(identifier: "id_ID")).environment(\.timeZone, jakarta).tint(Color("Lagoon"))
    }
}
struct Root: View {
    @Environment(Store.self) var s
    let index: Int
    @State private var path: [Page] = []
    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if s.scenario == "Failed load" || s.data == nil {
                    ContentUnavailableView { Label("Gagal memuat data", systemImage: "wifi.exclamationmark") } actions: { Button("Coba lagi") { s.data = try? Fixtures(); s.scenario = "Family demo" } }
                } else {
                    switch index {
                    case 0: Home()
                    case 1: Appointments()
                    case 2: Points()
                    case 3: History()
                    default: Account()
                    }
                }
            }.onAppear {
                if index == 1, let id = s.appointmentToOpen { path = [.appointment(id)]; s.appointmentToOpen = nil }
            }.navigationDestination(for: Page.self) { page in Detail(page: page) }
        }
    }
}
struct Deck<Content: View>: View {

    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ClinicStyle.sectionGap) { content }
                .frame(maxWidth: 620, alignment: .leading)
                .padding(20)
                .frame(maxWidth: .infinity)
        }
        .background(Color("Canvas").ignoresSafeArea())
    }
}
enum ClinicStyle {
    static let sectionGap: CGFloat = 24
    static let radius: CGFloat = 10
    static let ink = Color(red: 0.09, green: 0.24, blue: 0.22)
    static let mint = Color(red: 0.83, green: 0.93, blue: 0.85)
    static let display = Font.system(.largeTitle, design: .serif)
}

struct ClinicPress: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(reduceMotion ? nil : .spring(duration: 0.22), value: configuration.isPressed)
    }
}

extension View {
    func panel() -> some View { padding(16).frame(maxWidth:.infinity,alignment:.leading).background(Color("Surface"),in:.rect(cornerRadius:ClinicStyle.radius)) }
}
struct ProfileButton: View {
    @Environment(Store.self) var s
    var body: some View {
        if let p = s.profile {
            Button { s.sheet = .profiles } label: {
                HStack { Text(p.name.split(separator:" ").prefix(2).compactMap(\.first).map(String.init).joined()).font(.headline).frame(width:40,height:40).background(Color("Sky"),in:.circle)
                    VStack(alignment:.leading) { Text(p.name).font(.headline); Text(p.relationship.label).font(.caption).foregroundStyle(.secondary) }
                    Spacer(); Image(systemName:"chevron.up.chevron.down").font(.caption)
                }.frame(minHeight:44)
            }.buttonStyle(.plain).accessibilityLabel("Pilih profil, " + p.name + ", " + p.relationship.label)
        }
    }
}
struct Profiles: View {
    @Environment(Store.self) var s
    var body: some View { List(s.profiles) { p in Button { s.choose(p.id) } label: { HStack { VStack(alignment:.leading) { Text(p.name); Text(p.relationship.label).font(.caption) }; Spacer(); if s.selected == p.id { Image(systemName:"checkmark") } } } }.navigationTitle("Pilih profil") }
}
struct Gate: View {
    @Environment(Store.self) var s
    var body: some View {
        if !s.signed { Button("Masuk untuk melanjutkan") { s.sheet = .signIn } }
        else if case .pendingClinicReview = s.profile?.link { VStack(alignment:.leading) { Text("Menunggu verifikasi klinik"); NavigationLink("Hubungi klinik", value:Page.support) } }
        else { Button("Hubungkan data pasien") { s.sheet = .link } }
    }
}
struct BookButton: View {
    @Environment(Store.self) var s
    var body: some View { Button { s.sheet = .booking } label: { Label("Buat janji",systemImage:"calendar.badge.plus").font(.headline).frame(maxWidth:.infinity,minHeight:40) }.padding(.vertical, 3).foregroundStyle(.white).background(ClinicStyle.ink, in: .rect(cornerRadius: ClinicStyle.radius)).buttonStyle(ClinicPress()) }
}
struct Status: View {
    let value: String
    var body: some View { Label(value, systemImage:value == "Dikonfirmasi" ? "checkmark.circle.fill" : "clock").font(.caption.bold()).foregroundStyle(value == "Dikonfirmasi" ? Color.teal : Color.primary).padding(.horizontal,9).padding(.vertical,5).background(.quaternary,in:.capsule) }
}
#Preview("Beranda") { ContentView() }

@MainActor private func sample(_ scenario: String, tab: Int = 0) -> ContentView {
    let store = Store()
    store.reset(scenario)
    store.tab = tab
    return ContentView(store: store)
}
#Preview("Tamu") { sample("Guest") }
#Preview("Poin") { sample("Family demo", tab:2) }
#Preview("Pemulihan") { sample("Failed load") }
