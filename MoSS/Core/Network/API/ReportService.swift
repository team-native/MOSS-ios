import Foundation

protocol ReportServiceProtocol {
    func fetchMyReports(type: ReportType?) async throws -> [ReportDTO]
    func fetchMyReport(reportId: String) async throws -> ReportDTO
    func reportInfoError(_ request: InfoErrorReportRequest) async throws -> ReportDTO
    func reportStudySpot(_ request: StudySpotReportRequest) async throws -> StudySpotReportResponse
}

final class ReportService: ReportServiceProtocol {
    private let network: NetworkServiceProtocol

    init(network: NetworkServiceProtocol = NetworkService.shared) {
        self.network = network
    }

    func fetchMyReports(type: ReportType? = nil) async throws -> [ReportDTO] {
        try await network.requestData(ReportAPI.myReports(type: type))
    }

    func fetchMyReport(reportId: String) async throws -> ReportDTO {
        try await network.requestData(ReportAPI.myReportDetail(reportId: reportId))
    }

    func reportInfoError(_ request: InfoErrorReportRequest) async throws -> ReportDTO {
        try await network.requestData(ReportAPI.infoError(request))
    }

    func reportStudySpot(_ request: StudySpotReportRequest) async throws -> StudySpotReportResponse {
        try await network.requestData(ReportAPI.studySpot(request))
    }
}
