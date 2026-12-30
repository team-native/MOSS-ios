import Foundation

/// 장소 조회 API (비회원도 사용)
enum PlaceAPI: Endpoint {
    case nearby(latitude: Double, longitude: Double, radiusMeters: Int?)
    case detail(placeId: String, latitude: Double?, longitude: Double?)
    case events(placeId: String)
    case photos(placeId: String)
    case products(placeId: String)

    var path: String {
        switch self {
        case .nearby: return "/main/places"
        case .detail(let placeId, _, _): return "/places/\(placeId)"
        case .events(let placeId): return "/places/\(placeId)/events"
        case .photos(let placeId): return "/places/\(placeId)/photos"
        case .products(let placeId): return "/places/\(placeId)/products"
        }
    }

    var method: HTTPMethod { .get }

    var queryItems: [URLQueryItem]? {
        switch self {
        case .nearby(let latitude, let longitude, let radiusMeters):
            var items = [
                URLQueryItem(name: "latitude", value: String(latitude)),
                URLQueryItem(name: "longitude", value: String(longitude))
            ]
            if let radiusMeters {
                items.append(URLQueryItem(name: "radiusMeters", value: String(radiusMeters)))
            }
            return items
        case .detail(_, let latitude?, let longitude?):
            // 거리 계산은 위도·경도를 함께 보내야 한다 (하나만 보내면 400)
            return [
                URLQueryItem(name: "latitude", value: String(latitude)),
                URLQueryItem(name: "longitude", value: String(longitude))
            ]
        default:
            return nil
        }
    }

    var requiresAuth: Bool {
        switch self {
        // 로그인 회원이면 찜 여부를 받기 위해 토큰을 함께 보낸다 (비회원은 토큰 없이 요청)
        case .detail: return true
        default: return false
        }
    }
}
