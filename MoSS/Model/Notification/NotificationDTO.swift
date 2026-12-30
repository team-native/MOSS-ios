import Foundation

struct NotificationDTO: Decodable, Identifiable {
    @FlexibleID var id: String
    let type: String
    let title: String
    let message: String
    let targetPath: String?
    let read: Bool
    let createdAt: String?
}

/// GET /notifications 응답 data
struct NotificationsResponse: Decodable {
    let notifications: [NotificationDTO]
    let page: Int
    let size: Int
    let hasNext: Bool
    let unreadCount: Int
}

/// 서버 enum PushPlatform
enum PushPlatform: String, Encodable {
    case android = "ANDROID"
    case ios = "IOS"
}

/// POST·DELETE /notifications/devices 요청
struct PushDeviceRequest: Encodable {
    let token: String
    let platform: PushPlatform
}
