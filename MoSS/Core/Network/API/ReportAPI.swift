import Foundation

enum ReportAPI: Endpoint {
    case myReports(type: ReportType?)
    case myReportDetail(reportId: String)
    case infoError(InfoErrorReportRequest)
    case studySpot(StudySpotReportRequest)

    var path: String {
        switch self {
        case .myReports: return "/reports/my"
        case .myReportDetail(let reportId): return "/reports/my/\(reportId)"
        case .infoError: return "/reports/info-errors"
        case .studySpot: return "/reports/study-spots"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .myReports, .myReportDetail: return .get
        case .infoError, .studySpot: return .post
        }
    }

    var body: Encodable? {
        switch self {
        case .infoError(let request): return request
        case .studySpot(let request): return request
        default: return nil
        }
    }

    var queryItems: [URLQueryItem]? {
        guard case .myReports(let type?) = self else { return nil }
        return [URLQueryItem(name: "type", value: type.rawValue)]
    }

    var requiresAuth: Bool { true }
}
