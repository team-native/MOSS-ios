import Foundation

/// 로그인 회원의 계정 API (/auth/profile, /auth/delete-account)
enum ProfileAPI: Endpoint {
    case profile
    case update(ProfileUpdateRequest)
    case setSchool(SchoolRequest)
    case clearSchool
    case deleteAccount

    var path: String {
        switch self {
        case .profile, .update: return "/auth/profile"
        case .setSchool, .clearSchool: return "/auth/profile/school"
        case .deleteAccount: return "/auth/delete-account"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .profile: return .get
        case .update: return .patch
        case .setSchool: return .put
        case .clearSchool: return .delete
        case .deleteAccount: return .post
        }
    }

    var body: Encodable? {
        switch self {
        case .update(let request): return request
        case .setSchool(let request): return request
        default: return nil
        }
    }

    var requiresAuth: Bool { true }
}
