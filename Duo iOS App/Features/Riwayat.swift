import SwiftUI

extension PortalInvoice {
    var paymentLabel: String {
        switch status {
        case .paid: "Lunas"
        case .unpaid: "Belum dibayar"
        case .partiallyPaid: "Dibayar sebagian"
        }
    }
}

struct History: View {
    @Environment(Store.self) private var store
    @State private var billing = false

    var body: some View {
        Deck {
            ProfileButton()
            if store.linked {
                Picker("Riwayat", selection: $billing) {
                    Text("Kunjungan").tag(false)
                    Text("Tagihan").tag(true)
                }.pickerStyle(.segmented)
                if billing, let bill = store.invoice {
                    NavigationLink(value: Page.invoice(bill.id)) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(civilDate(bill.issuedOn)).foregroundStyle(.secondary)
                            Text(rupiah(bill.total)).font(ClinicStyle.display)
                            Divider()
                            AdaptiveRow {
                                Text(bill.number).font(.footnote.monospaced())
                                Spacer(minLength: 0)
                                Status(value: bill.paymentLabel).foregroundStyle(ClinicStyle.accent)
                            }
                        }.panel()
                    }.buttonStyle(ClinicPress())
                } else if !billing, let visit = store.visit {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(civilDate(visit.visitDate)).font(ClinicStyle.heading)
                        Divider()
                        RouteRow(
                            title: visit.treatments.map(\.name).joined(separator: ", "),
                            icon: "cross.case", page: .visit(visit.id),
                            detail: doctor(visit.doctorID) + " · " + branch(visit.clinicID))
                    }
                } else {
                    EmptyState(title: billing ? "Belum ada tagihan" : "Belum ada kunjungan", icon: "clock")
                }
            } else {
                Gate()
            }
        }.navigationTitle("Riwayat")
    }
}

struct VisitDetail: View {
    @Environment(Store.self) private var store
    let visit: PortalVisit
    var body: some View {
        Deck {
            Heading(title: civilDate(visit.visitDate), context: store.profile?.name)
            DentistHeader(id: visit.doctorID, clinic: visit.clinicID)
            VStack(alignment: .leading, spacing: 16) {
                Text("Perawatan").font(ClinicStyle.heading)
                ForEach(visit.treatments) { treatment in
                    Divider()
                    LabeledContent(treatment.name, value: treatment.toothNumber.map { "Gigi " + $0 } ?? "")
                }
            }.panel()
            if let bill = store.invoice, bill.issuedOn == visit.visitDate {
                RouteRow(
                    title: "Lihat tagihan", icon: "doc.text", page: .invoice(bill.id),
                    detail: rupiah(bill.total))
            }
            BookButton(clinic: visit.clinicID)
        }.navigationTitle("Detail kunjungan")
    }
}

struct InvoiceDetail: View {
    @Environment(Store.self) private var store
    let bill: PortalInvoice
    var body: some View {
        Deck {
            Heading(title: rupiah(bill.total), context: store.profile?.name)
            VStack(alignment: .leading, spacing: 16) {
                Text(bill.number).font(.subheadline.monospaced()).textSelection(.enabled)
                AdaptiveRow {
                    Text(civilDate(bill.issuedOn))
                    Spacer(minLength: 0)
                    Status(value: bill.paymentLabel).foregroundStyle(ClinicStyle.accent)
                }
                Divider()
                ForEach(bill.lines) { line in LabeledContent(line.title, value: rupiah(line.amount)) }
                if bill.discount > 0 { LabeledContent("Diskon", value: "−" + rupiah(bill.discount)) }
                Divider()
                LabeledContent("Total", value: rupiah(bill.total)).bold()
            }.monospacedDigit().panel()
            Text("Pembayaran").font(ClinicStyle.heading)
            ForEach(bill.payments) { payment in
                LabeledContent(
                    payment.method + " · " + civilDate(payment.date), value: rupiah(payment.amount))
            }
            Divider()
            LabeledContent("Sisa tagihan", value: rupiah(bill.remaining)).bold()
            RouteRow(title: "Tanyakan tagihan", icon: "bubble.left", page: .support)
        }.navigationTitle("Detail tagihan")
    }
}
