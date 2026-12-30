import Foundation

enum APIConfig {
    /// 빌드 설정에 따라 붙는 서버. Debug는 개발 서버, Release는 실제 서버를 쓴다.
    enum Server {
        case development
        case production

        static var current: Server {
            #if DEBUG
            return .development
            #else
            return .production
            #endif
        }

        // TODO: 백엔드에서 서버 주소를 받으면 각각 교체
        var baseURLString: String {
            switch self {
            case .development: return "https://dev-api.moss.example.com"
            case .production: return "https://api.moss.example.com"
            }
        }
    }

    /// Xcode 스킴의 Environment Variables에 넣으면 이 주소로 바꿔 실행한다. (로컬 서버 테스트용)
    static let baseURLOverrideKey = "MOSS_API_BASE_URL"

    static let baseURL: URL = {
        #if DEBUG
        // 실수로 배포 빌드가 테스트 서버를 보지 않도록 Debug에서만 덮어쓸 수 있게 한다
        if let override = ProcessInfo.processInfo.environment[baseURLOverrideKey],
           let url = URL(string: override.trimmingCharacters(in: .whitespacesAndNewlines)),
           url.scheme != nil {
            return url
        }
        #endif
        guard let url = URL(string: Server.current.baseURLString) else {
            preconditionFailure("APIConfig.Server의 주소 형식이 올바르지 않습니다.")
        }
        return url
    }()

    static let timeout: TimeInterval = 15
}
