import Foundation

enum NotificationAPI: Endpoint {
    case list(unreadOnly: Bool, page: Int, size: Int)
    case read(notificationId: String)
    case readAll
    case registerDevice(PushDeviceRequest)
    case unregisterDevice(PushDeviceRequest)

    var path: String {
        switch self {
        case .list: return "/notifications"
        case .read(let notificationId): return "/notifications/\(notificationId)/read"
        case .readAll: return "/notifications/read-all"
        case .registerDevice, .unregisterDevice: return "/notifications/devices"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .list: return .get
        case .read, .readAll: return .patch
        case .registerDevice: return .post
        case .unregisterDevice: return .delete
        }
    }

    var body: Encodable? {
        switch self {
        case .registerDevice(let request), .unregisterDevice(let request): return request
        default: return nil
        }
    }

    var queryItems: [URLQueryItem]? {
        guard case .list(let unreadOnly, let page, let size) = self else { return nil }
        return [
            URLQueryItem(name: "unreadOnly", value: String(unreadOnly)),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "size", value: String(size))
        ]
    }

    var requiresAuth: Bool { true }
}
