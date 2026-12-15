import SwiftUI
struct History: View {
    @Environment(Store.self) var s
    @State private var billing = false
    var body: some View {
        List {
            ProfileButton()
            if s.linked {
                Picker("Riwayat",selection:$billing) { Text("Kunjungan").tag(false); Text("Tagihan").tag(true) }.pickerStyle(.segmented)
                if let v = s.visit, let i = s.invoice {
                    Section(s.selected == PortalDemo.dewi.id ? "September 2026" : "Agustus 2026") {
                        if billing { NavigationLink(value:Page.invoice(i.id)) { VStack(alignment:.leading) { Text(i.number).font(.headline); Text(civilDate(i.issuedOn)); Text(rupiah(i.total)+" · Lunas") } } }
                        else { NavigationLink(value:Page.visit(v.id)) { VStack(alignment:.leading,spacing:5) { Text(v.treatments.map(\.name).joined(separator:", ")).font(.headline); Text(civilDate(v.visitDate)+" · "+branch(v.clinicID)); Text(doctor(v.doctorID)) } } }
                    }
                } else { Text("Belum ada riwayat") }
            } else { Gate() }
        }.navigationTitle("Riwayat")
    }
}
