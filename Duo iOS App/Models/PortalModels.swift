import Foundation

struct PortalCompany: Identifiable, Sendable {
    let id: UUID
    let slug: String
    let name: String
    let timeZoneID: String
    let loyaltyEnabled: Bool
}

struct PortalClinic: Identifiable, Sendable {
    let id: UUID
    let name: String
}

struct PortalDoctor: Identifiable, Sendable {
    let id: UUID
    let clinicID: UUID
    let name: String
}

enum PortalRelationship: Sendable {
    case selfProfile, child, spouse, parent, sibling, other
}

enum PortalProfileLink: Sendable {
    case unlinked
    case pendingClinicReview
    case linked(patientID: UUID, mrCode: String)
}

struct PortalProfile: Identifiable, Sendable {
    let id: UUID
    let name: String
    let relationship: PortalRelationship
    let link: PortalProfileLink

    var linkedPatientID: UUID? {
        guard case let .linked(patientID, _) = link else { return nil }
        return patientID
    }
}

struct PortalAccount: Identifiable, Sendable {
    let id: UUID
    let companyID: UUID
    let maskedEmail: String
    let profiles: [PortalProfile]
}

struct PortalSlot: Hashable, Sendable {
    let clinicID: UUID
    let doctorID: UUID
    let startsAt: Date
}

enum PortalAppointmentStatus: String, Sendable {
    case waiting, confirmed, cancelled
    case checkedIn = "checked_in"
}

enum PortalReservationStatus: Sendable {
    case pending
    case accepted(PortalAppointmentStatus)
    case rejected(reason: String)
    case cancelled
    case expired
}

struct PortalReservation: Identifiable, Sendable {
    let id: UUID
    let profileID: UUID
    let slot: PortalSlot
    let status: PortalReservationStatus

    func status(at now: Date) -> PortalReservationStatus {
        if case .pending = status, slot.startsAt <= now { return .expired }
        return status
    }

    func canCancel(at now: Date) -> Bool {
        switch status(at: now) {
        case .pending:
            return true
        case .accepted(.waiting), .accepted(.confirmed):
            return slot.startsAt.timeIntervalSince(now) >= 2 * 60 * 60
        default:
            return false
        }
    }
}

struct PortalTreatment: Identifiable, Sendable {
    let id: UUID
    let name: String
    let toothNumber: String?
}

struct PortalVisit: Identifiable, Sendable {
    let id: UUID
    let profileID: UUID
    let clinicID: UUID
    let doctorID: UUID
    let visitDate: String
    let treatments: [PortalTreatment]
}

struct PortalInvoiceLine: Identifiable, Sendable {
    let id: UUID
    let title: String
    let amount: Int
}

struct PortalPayment: Identifiable, Sendable {
    let id: UUID
    let date: String
    let method: String
    let amount: Int
}

enum PortalInvoiceStatus: Sendable {
    case unpaid, partiallyPaid, paid
}

struct PortalInvoice: Identifiable, Sendable {
    let id: UUID
    let profileID: UUID
    let number: String
    let issuedOn: String
    let lines: [PortalInvoiceLine]
    let discount: Int
    let payments: [PortalPayment]

    var total: Int { lines.reduce(0) { $0 + $1.amount } - discount }
    var paid: Int { payments.reduce(0) { $0 + $1.amount } }
    var remaining: Int { max(0, total - paid) }

    var status: PortalInvoiceStatus {
        if remaining == 0 { return .paid }
        return paid == 0 ? .unpaid : .partiallyPaid
    }
}

enum PortalNoticeDestination: Sendable {
    case reservation(UUID)
    case gift(UUID)
}

struct PortalNotice: Identifiable, Sendable {
    let id: UUID
    let profileID: UUID?
    let title: String
    let body: String
    let createdAt: Date
    var readAt: Date?
    let destination: PortalNoticeDestination?
}
