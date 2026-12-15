import Foundation

nonisolated struct DuoSuccess<Value: Decodable & Sendable>: Decodable, Sendable {
    let success: Bool
    let message: String
    let data: Value
    let meta: DuoListMeta?
}

nonisolated struct DuoListMeta: Decodable, Sendable {
    let page: Int?
    let total: Int?
    let nextCursor: String?
}

nonisolated struct DuoNamedRecord: Decodable, Sendable {
    let id: UUID
    let name: String
}

nonisolated struct DuoNamedActor: Decodable, Sendable {
    let name: String
}

nonisolated enum CRMContentType: String, Decodable, Sendable {
    case article = "ARTICLE"
    case video = "VIDEO"
    case banner = "BANNER"
    case promo = "PROMO"
    case popup = "POPUP"
    case service = "SERVICE"
}

nonisolated enum CRMContentStatus: String, Decodable, Sendable {
    case live, scheduled, ended, inactive
}

nonisolated struct CRMContentPromoDTO: Decodable, Sendable {
    let id: UUID
    let code: String?
    let name: String
    let startDate: String?
    let endDate: String?
    let isActive: Bool
}

nonisolated struct CRMContentDTO: Decodable, Sendable, Identifiable {
    let id: UUID
    let type: CRMContentType
    let title: String
    let summary: String?
    let imageKey: String?
    let link: String?
    let priceFrom: Int?
    let priceTo: Int?
    let promo: CRMContentPromoDTO?
    let publishStart: Date?
    let publishEnd: Date?
    let isActive: Bool
    let status: CRMContentStatus
    let sort: Int
    let createdAt: Date
    let updatedAt: Date
}

nonisolated struct CRMContactDTO: Decodable, Sendable, Identifiable {
    let id: UUID
    let name: String
    let phone: String
    let defaultMessage: String?
    let clinic: DuoNamedRecord?
    let isActive: Bool
    let sort: Int
    let createdAt: Date
    let updatedAt: Date
}

nonisolated struct CRMTierDTO: Decodable, Sendable, Identifiable {
    let id: UUID
    let name: String
    let minPoints: Int
    let description: String?
    let sort: Int
    let createdAt: Date
    let updatedAt: Date
}

nonisolated struct CRMGiftDTO: Decodable, Sendable, Identifiable {
    let id: UUID
    let name: String
    let description: String?
    let imageKey: String?
    let pointCost: Int
    let stock: Int
    let isActive: Bool
    let sort: Int
    let createdAt: Date
    let updatedAt: Date
}

nonisolated enum CRMGiftClaimStatus: String, Decodable, Sendable {
    case claimed = "CLAIMED"
    case cancelled = "CANCELLED"
}

nonisolated struct CRMClaimPatientDTO: Decodable, Sendable {
    let id: UUID
    let name: String
    let mrCode: String
}

nonisolated struct CRMGiftClaimDTO: Decodable, Sendable, Identifiable {
    let id: UUID
    let clinic: DuoNamedRecord
    let patient: CRMClaimPatientDTO
    let gift: DuoNamedRecord
    let qty: Int
    let unitPoints: Int
    let totalPoints: Int
    let status: CRMGiftClaimStatus
    let claimedAt: Date
    let claimedBy: DuoNamedActor?
    let cancelledAt: Date?
    let cancelledBy: DuoNamedActor?
    let cancelReason: String?
}

nonisolated enum CRMTemplateKind: String, Decodable, Sendable {
    case reservationAccepted = "RESERVATION_ACCEPTED"
    case reservationRejected = "RESERVATION_REJECTED"
    case reminderD0 = "REMINDER_D0"
    case reminderD1 = "REMINDER_D1"
    case reminderD2 = "REMINDER_D2"
    case birthday = "BIRTHDAY"
    case referralAwarded = "REFERRAL_AWARDED"
    case giftClaimed = "GIFT_CLAIMED"
    case giftCancelled = "GIFT_CANCELLED"
}

nonisolated struct CRMTemplateDTO: Decodable, Sendable {
    let kind: CRMTemplateKind
    let title: String
    let body: String
    let isEnabled: Bool
    let isCustomised: Bool
    let defaultTitle: String
    let defaultBody: String
    let placeholders: [String]
    let updatedAt: Date?
}

nonisolated enum PointPeriodType: String, Decodable, Sendable {
    case day = "DAY"
    case week = "WEEK"
    case month = "MONTH"
    case year = "YEAR"
}

nonisolated struct PointProgramDTO: Decodable, Sendable {
    let id: UUID
    let name: String
    let spendPerPoint: Int
    let pointValue: Int
    let activePeriod: Int?
    let periodType: PointPeriodType?
}

nonisolated struct PointsExpiringDTO: Decodable, Sendable {
    let points: Int
    let expiresOn: String
}

nonisolated struct PatientPointSummaryDTO: Decodable, Sendable {
    let patientId: UUID
    let balance: Int
    let balanceValue: Int?
    let totalEarned: Int
    let totalRedeemed: Int
    let totalExpired: Int
    let totalRedeemedValue: Int
    let firstEarnedOn: String?
    let lastExpiredOn: String?
    let expiringSoon: PointsExpiringDTO?
    let activeProgram: PointProgramDTO?
}

nonisolated enum PatientPointEntryType: String, Decodable, Sendable {
    case earn, redeem, reversal, adjustment, expired
}

nonisolated enum PatientPointDirection: String, Decodable, Sendable {
    case incoming = "in"
    case outgoing = "out"
}

nonisolated struct PointInvoiceDTO: Decodable, Sendable {
    let id: UUID
    let paymentCode: String
}

nonisolated struct PatientPointEntryDTO: Decodable, Sendable, Identifiable {
    let id: String
    let entryType: PatientPointEntryType
    let direction: PatientPointDirection
    let points: Int
    let remainingPoints: Int?
    let amount: Int?
    let expiresOn: String?
    let lotDate: String?
    let invoice: PointInvoiceDTO?
    let clinic: DuoNamedRecord?
    let note: String?
    let date: String
    let createdAt: Date
    let createdBy: DuoNamedActor?
}

func makeDuoJSONDecoder() -> JSONDecoder {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .custom { value in
        let container = try value.singleValueContainer()
        let raw = try container.decode(String.self)
        let parser = ISO8601DateFormatter()
        parser.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = parser.date(from: raw) { return date }
        parser.formatOptions = [.withInternetDateTime]
        if let date = parser.date(from: raw) { return date }
        throw DecodingError.dataCorruptedError(
            in: container, debugDescription: "Expected an ISO 8601 timestamp"
        )
    }
    return decoder
}
