import Foundation

/// 서버 enum ReportType
enum ReportType: String, Codable {
    case studySpot = "STUDY_SPOT"
    case infoError = "INFO_ERROR"
    case review = "REVIEW"
}

/// 서버 enum ReportStatus { RECEIVED, UNDER_REVIEW, ACCEPTED, REJECTED, COMPLETED }
enum ReportStatusText {
    static func title(for serverValue: String?) -> String {
        switch serverValue?.uppercased() {
        case "RECEIVED": return "접수"
        case "UNDER_REVIEW": return "검토 중"
        case "ACCEPTED", "COMPLETED": return "반영 완료"
        case "REJECTED": return "미반영"
        default: return serverValue ?? ""
        }
    }
}

/// 서버 enum InfoErrorIssueType
enum InfoErrorIssueType: String, Codable {
    case price = "PRICE"
    case ageRestriction = "AGE_RESTRICTION"
    case operatingHours = "OPERATING_HOURS"
    case noise = "NOISE"
    case facilities = "FACILITIES"
    case other = "OTHER"

    var title: String {
        switch self {
        case .price: return "가격"
        case .ageRestriction: return "연령 제한"
        case .operatingHours: return "운영 시간"
        case .noise: return "소음"
        case .facilities: return "구비 시설"
        case .other: return "기타"
        }
    }

    /// 정보 오류 제보 화면의 카테고리 문구를 서버 값으로 바꾼다.
    init(displayText: String) {
        self = Self.allValues.first { $0.title == displayText } ?? .other
    }

    private static let allValues: [InfoErrorIssueType] = [.price, .ageRestriction, .operatingHours, .noise, .facilities, .other]
}

/// 내 제보 (목록·상세·정보 오류 제보 응답 공통)
struct ReportDTO: Decodable, Identifiable {
    @FlexibleID var id: String
    let reportNumber: String
    let reportType: String
    let status: String
    let placeName: String?
    let address: String?
    @FlexibleOptionalID var placeId: String?
    @FlexibleOptionalID var reviewId: String?
    let issueType: String?
    let content: String?
    let photoUrls: [String]?
    let resultReason: String?
    let createdAt: String?
    let updatedAt: String?
}

/// POST /reports/info-errors 요청
struct InfoErrorReportRequest: Encodable {
    let placeId: Int
    let issueType: InfoErrorIssueType
    let content: String
    let photoUrls: [String]
}

/// POST /reports/study-spots 요청
struct StudySpotReportRequest: Encodable {
    let placeName: String
    let address: String
    let placeType: String
    let recommendationReason: String
    let photoUrls: [String]
}

/// POST /reports/study-spots 응답 data
struct StudySpotReportResponse: Decodable {
    let alreadyRegistered: Bool
    @FlexibleOptionalID var existingPlaceId: String?
    let report: ReportDTO?
}
