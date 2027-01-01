import UIKit
import UserNotifications

/// APNs 기기 토큰은 UIApplicationDelegate로만 받을 수 있어 SwiftUI 앱에 붙여 쓴다.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        PushTokenProvider.configure()
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        PushTokenProvider.setAPNsToken(deviceToken)
        Task { @MainActor in
            PushNotificationManager.shared.didReceiveDeviceToken(deviceToken)
        }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        // Push Notifications 설정이 없거나 시뮬레이터 환경이면 실패한다. 앱 사용에는 지장이 없다.
        #if DEBUG
        print("[Push] 기기 등록 실패: \(error.localizedDescription)")
        #endif
    }

    /// 앱을 쓰는 중에 온 알림도 배너로 보여준다
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
