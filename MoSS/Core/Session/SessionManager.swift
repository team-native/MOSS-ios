import Foundation

/// 앱 전체의 로그인 상태를 관리한다.
@MainActor
final class SessionManager: ObservableObject {
    enum State: Equatable {
        case loggedOut
        case guest
        case loggedIn(User?)
    }

    @Published private(set) var state: State

    private let authService: AuthServiceProtocol
    private let tokenStorage: TokenStorage

    init(authService: AuthServiceProtocol = AuthService(), tokenStorage: TokenStorage = .shared) {
        self.authService = authService
        self.tokenStorage = tokenStorage
        // 자동 로그인: 저장된 토큰이 있으면 로그인 상태로 시작
        self.state = tokenStorage.hasToken ? .loggedIn(nil) : .loggedOut
        if tokenStorage.hasToken {
            Task { await PushNotificationManager.shared.didLogin() }
        }

        NotificationCenter.default.addObserver(
            forName: .sessionExpired,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                PushNotificationManager.shared.didEndSession()
                self?.state = .loggedOut
            }
        }
    }

    var isGuest: Bool {
        state == .guest
    }

    func didLogin(_ user: User) {
        state = .loggedIn(user)
        Task { await PushNotificationManager.shared.didLogin() }
    }

    func continueAsGuest() {
        state = .guest
    }

    /// 서버 요청 없이 현재 기기의 세션과 자동 로그인 토큰만 지운다.
    func logoutLocally() {
        tokenStorage.clear()
        PushNotificationManager.shared.didEndSession()
        state = .loggedOut
    }

    func logout() async {
        if case .loggedIn = state {
            await PushNotificationManager.shared.willLogout()
            await authService.logout()
        }
        state = .loggedOut
    }
}
