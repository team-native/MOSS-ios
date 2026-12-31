import Foundation

/// 서버 enum VerificationStatus
enum VerificationStatus: String, Codable {
    case received = "RECEIVED"
    case documentReview = "DOCUMENT_REVIEW"
    case approved = "APPROVED"
    case needsSupplement = "NEEDS_SUPPLEMENT"
    case rejected = "REJECTED"

    var title: String {
        switch self {
        case .received: return "접수 완료"
        case .documentReview: return "서류 검토 중"
        case .approved: return "승인 완료"
        case .needsSupplement: return "보완 요청"
        case .rejected: return "반려"
        }
    }
}

/// 사업자 인증 신청 (POST /business/verification, GET /business/verification/me 응답 data)
struct BusinessVerificationDTO: Decodable {
    @FlexibleID var id: String
    let accountName: String
    let accountEmail: String
    let registrationNumber: String
    let representativeName: String
    let openingDate: String
    let documentName: String
    let status: VerificationStatus
    let reviewReason: String?
    let submittedAt: String?
    let updatedAt: String?
}

/// POST /business/verification 요청 (multipart)
struct BusinessVerificationRequest {
    /// 숫자 10자리
    let registrationNumber: String
    let representativeName: String
    /// YYYY-MM-DD
    let openingDate: String
    let privacyConsent: Bool
    let certificateFileName: String
    let certificateData: Data
}

/// 업주 매장 정보 (GET·PUT /business/places/{placeId} 응답 data)
struct BusinessPlaceDTO: Decodable {
    @FlexibleID var placeId: String
    let name: String
    let address: String
    let placeType: String
    let latitude: Double
    let longitude: Double
    let contactNumber: String?
    let description: String?
    let operatingHours: String?
    let holidays: String?
    let minimumHourlyPrice: Int
    let maximumHourlyPrice: Int
    let ageRestriction: String
    let preferredAgeGroups: [String]
    let noiseLevel: String
    let callAvailability: String
    let laptopAllowed: Bool?
    let facilities: [String]
    let informationUpdatedAt: String?

    /// 일부 항목만 바꿀 때 나머지는 현재 값 그대로 보내기 위해 요청으로 바꾼다.
    func makeUpdateRequest() -> BusinessPlaceUpdateRequest {
        BusinessPlaceUpdateRequest(
            name: name,
            address: address,
            placeType: placeType,
            latitude: latitude,
            longitude: longitude,
            contactNumber: contactNumber,
            description: description,
            operatingHours: operatingHours,
            holidays: holidays,
            minimumHourlyPrice: minimumHourlyPrice,
            maximumHourlyPrice: maximumHourlyPrice,
            ageRestriction: ageRestriction,
            preferredAgeGroups: preferredAgeGroups,
            noiseLevel: noiseLevel,
            callAvailability: callAvailability,
            facilities: facilities
        )
    }
}

/// PUT /business/places/{placeId} 요청
struct BusinessPlaceUpdateRequest: Encodable {
    var name: String
    var address: String
    var placeType: String
    var latitude: Double
    var longitude: Double
    var contactNumber: String?
    var description: String?
    var operatingHours: String?
    var holidays: String?
    var minimumHourlyPrice: Int
    var maximumHourlyPrice: Int
    var ageRestriction: String
    var preferredAgeGroups: [String]
    var noiseLevel: String
    var callAvailability: String
    var facilities: [String]
}

/// 대시보드의 최근 정보 오류 제보 (명세에 항목 구조가 없어 필요한 값만 선택적으로 받는다)
struct DashboardReportDTO: Decodable {
    @FlexibleOptionalID var id: String?
    let issueType: String?
    let content: String?
    let status: String?
    let createdAt: String?
}

/// 대시보드의 최근 리뷰
struct DashboardReviewDTO: Decodable {
    @FlexibleOptionalID var id: String?
    let rating: Double?
    let content: String?
    let createdAt: String?
}

/// GET /business/places/{placeId}/dashboard 응답 data
struct BusinessDashboardDTO: Decodable {
    @FlexibleID var placeId: String
    let placeName: String
    let publiclyVisible: Bool
    let informationUpdatedAt: String?
    let totalReviewCount: Int
    let recentSevenDayReviewCount: Int
    let previousSevenDayReviewCount: Int
    let reviewCountChange: Int
    let unansweredReviewCount: Int
    let activeEventCount: Int
    let pendingInfoErrorReportCount: Int
    let recentInfoErrorReports: [DashboardReportDTO]?
    let recentReviews: [DashboardReviewDTO]?
}

/// POST·PUT /business/places/{placeId}/products 요청
struct ProductRequest: Encodable {
    let name: String
    let price: Int
    let status: ProductStatus
    let sortOrder: Int
}

/// PATCH /business/places/{placeId}/visibility 요청
struct VisibilityRequest: Encodable {
    let publiclyVisible: Bool
}

/// GET /business/places/me 응답 data (업주가 소유한 매장 목록)
/// 목록 항목의 형태가 명세에 없어 배열과 { places: [...] } 모두 받고, ID는 placeId·id 중 있는 값을 쓴다.
struct MyBusinessPlacesResponse: Decodable {
    let placeIds: [String]

    private enum CodingKeys: String, CodingKey { case places }

    init(from decoder: Decoder) throws {
        if let items = try? [Item](from: decoder) {
            placeIds = items.map(\.placeId)
        } else {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            placeIds = try container.decode([Item].self, forKey: .places).map(\.placeId)
        }
    }

    private struct Item: Decodable {
        let placeId: String

        private enum CodingKeys: String, CodingKey { case placeId, id }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let key: CodingKeys = container.contains(.placeId) ? .placeId : .id
            if let text = try? container.decode(String.self, forKey: key) {
                placeId = text
            } else {
                placeId = String(try container.decode(Int.self, forKey: key))
            }
        }
    }
}
