import Foundation

enum PortalDemo {
    static let now = instant("2026-11-17T01:40:00Z")
    static let company = PortalCompany(
        id: id(1), slug: "senyum-sehat", name: "Klinik Gigi Senyum Sehat",
        timeZoneID: "Asia/Jakarta", loyaltyEnabled: true
    )
    static let kemang = PortalClinic(id: id(2), name: "Kemang")
    static let bintaro = PortalClinic(id: id(3), name: "Bintaro")
    static let sari = PortalDoctor(id: id(101), clinicID: kemang.id, name: "drg. Sari Wulandari")
    static let maya = PortalDoctor(id: id(102), clinicID: bintaro.id, name: "drg. Maya Putri")

    static let dewi = PortalProfile(
        id: id(201), name: "Dewi Lestari", relationship: .selfProfile,
        link: .linked(patientID: id(4), mrCode: "KMNG-000412")
    )
    static let raka = PortalProfile(
        id: id(202), name: "Raka Pratama", relationship: .child,
        link: .linked(patientID: id(5), mrCode: "KMNG-000587")
    )
    static let sri = PortalProfile(
        id: id(203), name: "Sri Handayani", relationship: .parent, link: .unlinked
    )
    static let account = PortalAccount(
        id: id(200), companyID: company.id, maskedEmail: "dew•••@example.com",
        profiles: [dewi, raka, sri]
    )

    static let dewiAppointment = PortalReservation(
        id: id(301), profileID: dewi.id,
        slot: PortalSlot(
            clinicID: kemang.id, doctorID: sari.id, startsAt: instant("2026-11-20T03:30:00Z")
        ),
        status: .accepted(.confirmed)
    )
    static let rakaRequest = PortalReservation(
        id: id(302), profileID: raka.id,
        slot: PortalSlot(
            clinicID: bintaro.id, doctorID: maya.id, startsAt: instant("2026-11-28T02:00:00Z")
        ),
        status: .pending
    )
    static let kemangAvailableSlots = [
        PortalSlot(clinicID: kemang.id, doctorID: sari.id, startsAt: instant("2026-11-17T04:30:00Z")),
        PortalSlot(clinicID: kemang.id, doctorID: sari.id, startsAt: instant("2026-11-17T08:00:00Z"))
    ]

    static let dewiVisit = PortalVisit(
        id: id(401), profileID: dewi.id, clinicID: kemang.id, doctorID: sari.id,
        visitDate: "2026-09-12",
        treatments: [
            PortalTreatment(id: id(411), name: "Scaling", toothNumber: nil),
            PortalTreatment(id: id(412), name: "Tambal komposit", toothNumber: "36")
        ]
    )
    static let rakaVisit = PortalVisit(
        id: id(402), profileID: raka.id, clinicID: bintaro.id, doctorID: maya.id,
        visitDate: "2026-08-28",
        treatments: [PortalTreatment(id: id(413), name: "Aplikasi fluoride", toothNumber: nil)]
    )
    static let dewiInvoice = PortalInvoice(
        id: id(601), profileID: dewi.id, number: "INV-KMNG-2609-0031", issuedOn: "2026-09-12",
        lines: [
            PortalInvoiceLine(id: id(611), title: "Scaling", amount: 450_000),
            PortalInvoiceLine(id: id(612), title: "Tambal komposit", amount: 400_000)
        ],
        discount: 0,
        payments: [PortalPayment(id: id(621), date: "2026-09-12", method: "QRIS", amount: 850_000)]
    )
    static let rakaInvoice = PortalInvoice(
        id: id(602), profileID: raka.id, number: "INV-BNTR-2608-0019", issuedOn: "2026-08-28",
        lines: [PortalInvoiceLine(id: id(613), title: "Aplikasi fluoride", amount: 250_000)],
        discount: 0,
        payments: [PortalPayment(id: id(622), date: "2026-08-28", method: "QRIS", amount: 250_000)]
    )
    static let inbox = [
        PortalNotice(
            id: id(701), profileID: dewi.id, title: "Reservasi dikonfirmasi",
            body: "Janji Dewi di Kemang sudah dikonfirmasi.",
            createdAt: instant("2026-11-16T06:00:00Z"), readAt: nil,
            destination: .reservation(dewiAppointment.id)
        ),
        PortalNotice(
            id: id(702), profileID: nil, title: "Informasi layanan klinik",
            body: "Jam layanan cabang dapat dilihat di Jelajahi klinik.",
            createdAt: instant("2026-11-15T03:00:00Z"), readAt: nil, destination: nil
        )
    ]

    private static func id(_ number: Int) -> UUID {
        let suffix = String(format: "%012d", number)
        guard let id = UUID(uuidString: "00000000-0000-4000-8000-" + suffix) else {
            preconditionFailure("Invalid demo UUID")
        }
        return id
    }

    private static func instant(_ raw: String) -> Date {
        guard let date = ISO8601DateFormatter().date(from: raw) else {
            preconditionFailure("Invalid demo timestamp")
        }
        return date
    }
}
