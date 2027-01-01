import Foundation
#if canImport(FirebaseCore) && canImport(FirebaseMessaging)
import FirebaseCore
import FirebaseMessaging
#endif

/// 서버는 FCM으로 푸시를 보내서 FCM 토큰이 필요하다.
/// Firebase SDK(FirebaseMessaging)와 GoogleService-Info.plist가 모두 있을 때만 Firebase를 쓰고,
/// 없으면 기존처럼 APNs 토큰을 그대로 등록한다. (SDK를 넣기 전에도 빌드되도록 분리)
enum PushTokenProvider {
    /// Firebase를 쓸 수 있는 상태인지. 설정 파일 없이 FirebaseApp.configure()를 부르면 앱이 죽어서 먼저 확인한다.
    static var usesFirebase: Bool {
        #if canImport(FirebaseCore) && canImport(FirebaseMessaging)
        return Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil
        #else
        return false
        #endif
    }

    /// 앱 시작 시 한 번 부른다
    static func configure() {
        #if canImport(FirebaseCore) && canImport(FirebaseMessaging)
        guard usesFirebase else { return }
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
        Messaging.messaging().delegate = FCMTokenObserver.shared
        #endif
    }

    /// APNs 토큰을 받으면 Firebase에 넘겨 FCM 토큰과 연결한다
    static func setAPNsToken(_ deviceToken: Data) {
        #if canImport(FirebaseCore) && canImport(FirebaseMessaging)
        guard usesFirebase else { return }
        Messaging.messaging().apnsToken = deviceToken
        #endif
    }
}

#if canImport(FirebaseCore) && canImport(FirebaseMessaging)
/// FCM 토큰이 새로 나오거나 바뀌면 서버 등록으로 넘긴다
final class FCMTokenObserver: NSObject, MessagingDelegate {
    static let shared = FCMTokenObserver()

    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let fcmToken, !fcmToken.isEmpty else { return }
        Task { @MainActor in
            PushNotificationManager.shared.didReceiveToken(fcmToken)
        }
    }
}
#endif
