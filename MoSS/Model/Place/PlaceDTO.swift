import Foundation

/// GET /main/places 응답 data
struct NearbyPlacesResponse: Decodable {
    let latitude: Double
    let longitude: Double
    let radiusMeters: Int
    let places: [PlaceSummaryDTO]
}

/// 주변 장소·찜 목록·검색 결과의 장소 항목 (API마다 일부 필드만 내려온다)
struct PlaceSummaryDTO: Decodable {
    @FlexibleID var id: String
    let name: String
    let address: String
    let type: String?
    let latitude: Double
    let longitude: Double
    let hourlyPrice: Int
    let noiseLevel: String?
    let distanceMeters: Double?
    let currentlyPrivate: Bool?
    let ageRestriction: String?
    let callAllowed: Bool?
    let laptopAllowed: Bool?
}

/// GET /favorites 응답 data
struct FavoritePlacesResponse: Decodable {
    let places: [PlaceSummaryDTO]
}

/// GET /search/places 응답 data
struct PlaceSearchResponse: Decodable {
    let query: String
    let places: [PlaceSummaryDTO]
}

struct NoiseDistributionDTO: Decodable {
    let quiet: Double
    let normal: Double
    let talk: Double
}

/// GET /places/{placeId} 응답 data
struct PlaceDetailDTO: Decodable {
    @FlexibleID var id: String
    let name: String
    let address: String
    let type: String?
    let latitude: Double
    let longitude: Double
    let operatingHours: String?
    let contactNumber: String?
    let description: String?
    let holidays: String?
    let minimumHourlyPrice: Int
    let maximumHourlyPrice: Int
    let ageRestriction: String?
    let preferredAgeGroups: [String]?
    let noiseLevel: String?
    let outlets: Bool?
    let wifi: Bool?
    let printer: Bool?
    let locker: Bool?
    let parking: Bool?
    let beverages: Bool?
    let studyRoom: Bool?
    let outsideFoodAllowed: Bool?
    let callAvailability: String?
    let laptopAllowed: Bool?
    let averageRating: Double?
    let reviewCount: Int?
    let events: [PlaceEventDTO]?
    let noiseDistribution: NoiseDistributionDTO?
    let distanceMeters: Double?
    let favorited: Bool?
    let currentlyPrivate: Bool?
    let informationUpdatedAt: String?

    /// 상세 화면의 "구비 시설" 칩에 보여줄 이름
    var facilityTitles: [String] {
        var titles: [String] = []
        if wifi == true { titles.append(Facility.wifi.title) }
        if outlets == true { titles.append(Facility.outlets.title) }
        if studyRoom == true { titles.append(Facility.studyRoom.title) }
        if printer == true { titles.append(Facility.printer.title) }
        if locker == true { titles.append(Facility.locker.title) }
        if parking == true { titles.append(Facility.parking.title) }
        if beverages == true { titles.append(Facility.beverages.title) }
        if outsideFoodAllowed == true { titles.append(Facility.outsideFood.title) }
        if laptopAllowed == true { titles.append(Facility.laptop.title) }
        if callAvailability == "ROOM_ONLY" { titles.append(Facility.callRoom.title) }
        return titles
    }
}

/// 매장 사진 (고객용·업주용 공통)
struct PlacePhotoDTO: Decodable, Identifiable {
    @FlexibleID var id: String
    let url: String
    let originalFilename: String?
    let contentType: String?
    let representative: Bool
    let sortOrder: Int?
    let createdAt: String?

    /// 서버가 상대 경로(/places/1/photos/2)로 줄 수도 있어 baseURL 기준으로 풀어준다.
    var resolvedURL: URL? {
        if let url = URL(string: url), url.scheme != nil {
            return url
        }
        return URL(string: url, relativeTo: APIConfig.baseURL)?.absoluteURL
    }
}

/// GET /places/{placeId}/photos, GET /business/places/{placeId}/photos 응답 data
struct PlacePhotosResponse: Decodable {
    @FlexibleID var placeId: String
    let publiclyVisible: Bool
    let representativePhoto: PlacePhotoDTO?
    let photos: [PlacePhotoDTO]
}

/// 서버 enum ProductStatus
enum ProductStatus: String, Codable {
    case visible = "VISIBLE"
    case hidden = "HIDDEN"
    case soldOut = "SOLD_OUT"
}

/// 상품(메뉴·이용권)
struct ProductDTO: Decodable, Identifiable {
    @FlexibleID var id: String
    @FlexibleID var placeId: String
    let name: String
    let price: Int
    let status: ProductStatus
    let sortOrder: Int
    let createdAt: String?
    let updatedAt: String?
}
