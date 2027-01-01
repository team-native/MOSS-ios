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

        // 지금은 서버가 하나(dev 브랜치)라 둘 다 같은 주소를 쓴다.
        // TODO: HTTPS가 적용되면 https로 바꾸고 MoSS-Info.plist의 HTTP 허용(ATS 예외)을 지운다.
        // TODO: 운영 서버가 따로 생기면 production 주소를 교체한다.
        var baseURLString: String {
            switch self {
            case .development: return "http://service.gsmsv.site:25147"
            case .production: return "http://service.gsmsv.site:25147"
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
