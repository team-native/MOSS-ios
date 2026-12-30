import Foundation

/// 서버 enum EventTimeSlot
enum EventTimeSlot: String, Codable, CaseIterable {
    case morning = "MORNING"
    case afternoon = "AFTERNOON"
    case evening = "EVENING"
    case lateNight = "LATE_NIGHT"
}

/// 매장 이벤트 (고객용 진행 중 이벤트·업주 이벤트 목록 공통)
struct PlaceEventDTO: Decodable, Identifiable {
    @FlexibleID var id: String
    let title: String
    let startDate: String
    let endDate: String
    let targetTimeSlots: [String]?
    let content: String?
    let createdAt: String?
    let updatedAt: String?
    /// 명세에 값 목록이 없어 문자열로 받는다. (예: PENDING, APPROVED, REJECTED)
    let status: String?
    let revisionPending: Bool?
    let rejectionReason: String?
}

/// POST·PUT /business/places/{placeId}/events 요청
struct PlaceEventRequest: Encodable {
    let title: String
    let startDate: String
    let endDate: String
    let targetTimeSlots: [EventTimeSlot]
    let content: String
}
