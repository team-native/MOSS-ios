import Foundation

/// 알림 목록 화면. 목록을 페이지 단위로 불러오고 읽음 처리를 한다.
@MainActor
final class NotificationListViewModel: ObservableObject {
    @Published private(set) var notifications: [NotificationDTO] = []
    @Published private(set) var unreadCount = 0
    @Published private(set) var hasMore = false
    @Published private(set) var isLoading = false
    @Published private(set) var hasLoaded = false
    @Published var alertMessage: String?

    /// 서버 응답의 read는 바꿀 수 없어, 이 화면에서 읽음 처리한 알림을 따로 기억한다
    @Published private var readIDs: Set<String> = []

    private let notificationService: NotificationServiceProtocol
    private let pageSize = 20
    private var page = 0

    init(notificationService: NotificationServiceProtocol = NotificationService()) {
        self.notificationService = notificationService
    }

    func isRead(_ notification: NotificationDTO) -> Bool {
        notification.read || readIDs.contains(notification.id)
    }

    func load() async {
        isLoading = true
        defer {
            isLoading = false
            hasLoaded = true
        }
        do {
            let response = try await notificationService.fetchNotifications(unreadOnly: false, page: 0, size: pageSize)
            page = 0
            notifications = response.notifications
            unreadCount = response.unreadCount
            hasMore = response.hasNext
            readIDs = []
        } catch {
            alertMessage = "알림을 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    func loadMore() async {
        guard hasMore, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        guard let response = try? await notificationService.fetchNotifications(unreadOnly: false, page: page + 1, size: pageSize) else { return }
        page += 1
        let knownIDs = Set(notifications.map(\.id))
        notifications += response.notifications.filter { !knownIDs.contains($0.id) }
        hasMore = response.hasNext
    }

    func markAsRead(_ notification: NotificationDTO) async {
        guard !isRead(notification) else { return }
        // 화면에는 바로 반영하고, 실패하면 되돌린다
        readIDs.insert(notification.id)
        unreadCount = max(unreadCount - 1, 0)
        if (try? await notificationService.markAsRead(notificationId: notification.id)) == nil {
            readIDs.remove(notification.id)
            unreadCount += 1
        }
    }

    func markAllAsRead() async {
        guard unreadCount > 0 else { return }
        do {
            _ = try await notificationService.markAllAsRead()
            readIDs.formUnion(notifications.map(\.id))
            unreadCount = 0
        } catch {
            alertMessage = "알림을 읽음 처리하지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }
}
