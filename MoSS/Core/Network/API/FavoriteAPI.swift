import Foundation

enum FavoriteAPI: Endpoint {
    case list(latitude: Double, longitude: Double)
    case add(placeId: String)
    case remove(placeId: String)
    case restore(placeId: String)

    var path: String {
        switch self {
        case .list: return "/favorites"
        case .add(let placeId), .remove(let placeId): return "/favorites/\(placeId)"
        case .restore(let placeId): return "/favorites/\(placeId)/restore"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .list: return .get
        case .add, .restore: return .post
        case .remove: return .delete
        }
    }

    var queryItems: [URLQueryItem]? {
        guard case .list(let latitude, let longitude) = self else { return nil }
        return [
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude))
        ]
    }

    var requiresAuth: Bool { true }
}
