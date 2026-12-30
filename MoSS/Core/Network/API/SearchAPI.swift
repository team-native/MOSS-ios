import Foundation

/// GET /search/places 쿼리
struct PlaceSearchQuery {
    var query: String
    var maxPrice: Int?
    var noiseLevel: NoiseLevel?
    /// 200, 500, 1000 중 하나
    var distance: Int?
    var latitude: Double?
    var longitude: Double?
    var facilities: [Facility] = []
    var sort: PlaceSearchSort = .distance

    var queryItems: [URLQueryItem] {
        var items = [URLQueryItem(name: "query", value: query)]
        if let maxPrice { items.append(URLQueryItem(name: "maxPrice", value: String(maxPrice))) }
        if let noiseLevel { items.append(URLQueryItem(name: "noiseLevel", value: noiseLevel.rawValue)) }
        // 거리 필터는 좌표가 있어야 보낼 수 있다
        if let latitude, let longitude {
            items.append(URLQueryItem(name: "latitude", value: String(latitude)))
            items.append(URLQueryItem(name: "longitude", value: String(longitude)))
            if let distance { items.append(URLQueryItem(name: "distance", value: String(distance))) }
        }
        items += facilities.map { URLQueryItem(name: "facilities", value: $0.rawValue) }
        items.append(URLQueryItem(name: "sort", value: sort.rawValue))
        return items
    }
}

struct RecentSearchDTO: Decodable, Identifiable {
    @FlexibleID var id: String
    let query: String
    let searchedAt: String?
}

enum SearchAPI: Endpoint {
    case places(PlaceSearchQuery)
    case recent
    case deleteRecent(searchId: String)
    case deleteAllRecent

    var path: String {
        switch self {
        case .places: return "/search/places"
        case .recent, .deleteAllRecent: return "/search/recent"
        case .deleteRecent(let searchId): return "/search/recent/\(searchId)"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .places, .recent: return .get
        case .deleteRecent, .deleteAllRecent: return .delete
        }
    }

    var queryItems: [URLQueryItem]? {
        guard case .places(let query) = self else { return nil }
        return query.queryItems
    }

    var requiresAuth: Bool { true }
}
