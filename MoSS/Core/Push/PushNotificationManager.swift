import UIKit
import UserNotifications

/// 푸시 알림 권한·기기 토큰을 관리하고 서버에 기기를 등록·해제한다.
@MainActor
final class PushNotificationManager {
    static let shared = PushNotificationManager()

    private let notificationService: NotificationServiceProtocol
    private let defaults: UserDefaults
    private let tokenKey = "pushDeviceToken"

    /// 로그인 상태일 때만 서버에 등록한다. (기기 토큰이 로그인보다 늦게 올 수 있어 기억해 둔다)
    private var isLoggedIn = false

    private var deviceToken: String? {
        get { defaults.string(forKey: tokenKey) }
        set { defaults.set(newValue, forKey: tokenKey) }
    }

    /// 미리보기에서는 권한 창을 띄우거나 서버를 부르지 않는다
    private var isRunningForPreviews: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    init(notificationService: NotificationServiceProtocol = NotificationService(), defaults: UserDefaults = .standard) {
        self.notificationService = notificationService
        self.defaults = defaults
    }

    /// 로그인(자동 로그인 포함) 직후 부른다. 권한을 받으면 APNs 등록을 시작하고, 토큰은 AppDelegate로 들어온다. (Firebase를 쓰면 FCM 토큰으로 바뀌어 들어온다)
    func didLogin() async {
        guard !isRunningForPreviews else { return }
        isLoggedIn = true
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .badge, .sound])) ?? false
        guard granted else { return }
        UIApplication.shared.registerForRemoteNotifications()
        // 이미 받아 둔 토큰이 있으면 새 토큰을 기다리지 않고 바로 등록한다
        if let deviceToken {
            await register(deviceToken)
        }
    }

    /// 로그아웃 요청 전에 부른다. 해제 API도 인증이 필요해서 토큰을 지우기 전에 보내야 한다.
    func willLogout() async {
        guard isLoggedIn else { return }
        isLoggedIn = false
        guard let deviceToken else { return }
        // 해제에 실패해도 로그아웃은 계속한다
        try? await notificationService.unregisterDevice(token: deviceToken)
    }

    /// 세션이 끝났거나 계정을 지운 경우처럼 서버에 알릴 수 없을 때 부른다
    func didEndSession() {
        isLoggedIn = false
    }

    /// APNs 기기 토큰. Firebase를 쓰면 FCM 토큰이 따로 오므로 서버에는 APNs 토큰을 보내지 않는다.
    func didReceiveDeviceToken(_ data: Data) {
        guard !PushTokenProvider.usesFirebase else { return }
        didReceiveToken(data.map { String(format: "%02x", $0) }.joined())
    }

    /// 서버에 등록할 토큰 (Firebase를 쓰면 FCM 토큰, 아니면 APNs 토큰)
    func didReceiveToken(_ token: String) {
        let isNewToken = token != deviceToken
        deviceToken = token
        guard isLoggedIn, isNewToken else { return }
        Task { await register(token) }
    }

    private func register(_ token: String) async {
        // 실패해도 앱 사용에는 지장이 없어 알리지 않고, 다음 로그인 때 다시 등록한다
        try? await notificationService.registerDevice(token: token)
    }
}
