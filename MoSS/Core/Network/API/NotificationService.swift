import Foundation

protocol NotificationServiceProtocol {
    func fetchNotifications(unreadOnly: Bool, page: Int, size: Int) async throws -> NotificationsResponse
    func markAsRead(notificationId: String) async throws -> NotificationDTO
    func markAllAsRead() async throws -> Int
    func registerDevice(token: String) async throws
    func unregisterDevice(token: String) async throws
}

final class NotificationService: NotificationServiceProtocol {
    private let network: NetworkServiceProtocol

    init(network: NetworkServiceProtocol = NetworkService.shared) {
        self.network = network
    }

    func fetchNotifications(unreadOnly: Bool = false, page: Int = 0, size: Int = 20) async throws -> NotificationsResponse {
        try await network.requestData(NotificationAPI.list(unreadOnly: unreadOnly, page: page, size: size))
    }

    func markAsRead(notificationId: String) async throws -> NotificationDTO {
        try await network.requestData(NotificationAPI.read(notificationId: notificationId))
    }

    /// 읽음 처리된 알림 수를 반환한다.
    func markAllAsRead() async throws -> Int {
        try await network.requestData(NotificationAPI.readAll)
    }

    func registerDevice(token: String) async throws {
        try await network.requestVoid(NotificationAPI.registerDevice(PushDeviceRequest(token: token, platform: .ios)))
    }

    func unregisterDevice(token: String) async throws {
        try await network.requestVoid(NotificationAPI.unregisterDevice(PushDeviceRequest(token: token, platform: .ios)))
    }
}
