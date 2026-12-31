import Foundation

/// 업주 답글
struct ReviewReplyDTO: Decodable {
    let content: String
    let createdAt: String?
    let updatedAt: String?
    let editableUntil: String?
}

/// GET /review/places/{placeId}의 리뷰 항목
struct PlaceReviewDTO: Decodable, Identifiable {
    @FlexibleID var id: String
    let rating: Double
    let noiseLevel: String?
    let content: String
    let photoUrls: [String]?
    let createdAt: String?
    let businessReply: ReviewReplyDTO?
}

/// GET /review/places/{placeId} 응답 data
struct PlaceReviewsResponse: Decodable {
    @FlexibleID var placeId: String
    let reviewCount: Int
    let averageRating: Double?
    let noiseDistribution: NoiseDistributionDTO?
    let reviews: [PlaceReviewDTO]
    let page: Int
    let pageSize: Int
    let hasNext: Bool
}

/// 내가 쓴 리뷰 (작성·수정·삭제·복구·내 리뷰 목록 응답 공통)
struct MyReviewDTO: Decodable, Identifiable {
    @FlexibleID var id: String
    @FlexibleID var placeId: String
    let placeName: String
    let rating: Double
    let noiseLevel: String?
    let content: String
    let photoUrls: [String]?
    let createdAt: String?
    let updatedAt: String?
    let deletedAt: String?
    let restoreUntil: String?
}

/// POST /review/places/{placeId}, PUT /review/{reviewId} 요청
struct ReviewRequest: Encodable {
    let rating: Double
    let noiseLevel: NoiseLevel
    let content: String
    let photoUrls: [String]
}

/// 서버 enum ReviewReportReason
enum ReviewReportReason: String, Codable, CaseIterable {
    case abuse = "ABUSE"
    case falseInformation = "FALSE_INFORMATION"
    case advertisementOrSpam = "ADVERTISEMENT_OR_SPAM"
    case personalInformation = "PERSONAL_INFORMATION"
    case other = "OTHER"

    /// 화면의 신고 사유 문구를 서버 값으로 바꾼다.
    init(displayText: String) {
        switch displayText {
        case let text where text.contains("욕설") || text.contains("비방"): self = .abuse
        case let text where text.contains("허위"): self = .falseInformation
        case let text where text.contains("광고") || text.contains("도배"): self = .advertisementOrSpam
        case let text where text.contains("개인정보"): self = .personalInformation
        default: self = .other
        }
    }
}

/// POST /review/{reviewId}/reports 요청
struct ReviewReportRequest: Encodable {
    let reason: ReviewReportReason
    let detail: String
}

/// POST /review/{reviewId}/reports 응답 data
struct ReviewReportResponse: Decodable {
    @FlexibleID var id: String
    let reportNumber: String
    let reportType: String?
    let status: String
    let createdAt: String?
}

/// 업주 매장 리뷰 항목 (GET /business/reviews)
struct BusinessReviewDTO: Decodable, Identifiable {
    @FlexibleID var id: String
    let placeName: String?
    let rating: Double
    let noiseLevel: String?
    let content: String
    let photoUrls: [String]?
    let createdAt: String?
    let reply: ReviewReplyDTO?
}

/// GET /business/reviews 응답 data
struct BusinessReviewsResponse: Decodable {
    @FlexibleID var placeId: String
    let reviews: [BusinessReviewDTO]
    let page: Int
    let pageSize: Int
    let hasNext: Bool
}

/// 업주 리뷰 필터 (서버 enum ReplyFilter)
enum BusinessReviewFilter: String {
    case all = "ALL"
    case unanswered = "UNANSWERED"
    case answered = "ANSWERED"
}

/// POST·PUT /business/reviews/{reviewId}/reply 요청
struct ReviewReplyRequest: Encodable {
    let content: String
}

/// POST /review/photos 응답 data
/// 응답 형태가 명세에 없어 URL 문자열과 { photoUrl | url } 객체를 모두 받는다.
struct ReviewPhotoUploadResponse: Decodable {
    let url: String

    private enum CodingKeys: String, CodingKey { case photoUrl, url }

    init(from decoder: Decoder) throws {
        if let text = try? decoder.singleValueContainer().decode(String.self) {
            url = text
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        url = try container.decodeIfPresent(String.self, forKey: .photoUrl)
            ?? container.decode(String.self, forKey: .url)
    }
}
