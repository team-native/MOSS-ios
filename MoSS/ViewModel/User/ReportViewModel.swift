import Foundation

/// 내 제보 내역과 장소 정보 오류 제보를 담당한다.
@MainActor
final class ReportViewModel: ObservableObject {
    @Published var reports: [ReportRecord] = []
    @Published private(set) var isSubmitting = false
    @Published var alertMessage: String?

    private let reportService: ReportServiceProtocol

    init(reportService: ReportServiceProtocol = ReportService()) {
        self.reportService = reportService
    }

    func loadReports() async {
        do {
            // 리뷰 신고는 제보 내역 화면(스팟·정보 오류)에 보여주지 않는다
            reports = try await reportService.fetchMyReports(type: nil)
                .filter { $0.reportType != ReportType.review.rawValue }
                .map { ReportRecord(dto: $0) }
        } catch {
            alertMessage = "제보 내역을 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    /// 정보 오류 제보 화면에서 만든 기록(title: "장소명 · 항목", summary: 내용)을 서버에 제출한다.
    func submitInfoError(placeId: String, draft: ReportRecord) async -> ReportRecord? {
        guard let numericPlaceId = Int(placeId) else {
            alertMessage = "제보할 장소 정보를 확인할 수 없어요."
            return nil
        }
        let categoryText = draft.title.components(separatedBy: " · ").last ?? ""
        let content = draft.summary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (10...500).contains(content.count) else {
            alertMessage = "제보 내용은 10자 이상 500자 이하로 입력해주세요."
            return nil
        }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let saved = try await reportService.reportInfoError(
                InfoErrorReportRequest(
                    placeId: numericPlaceId,
                    issueType: InfoErrorIssueType(displayText: categoryText),
                    content: content,
                    // 사진 업로드 API가 명세에 없어 사진 주소는 아직 보내지 않는다
                    photoUrls: []
                )
            )
            var record = ReportRecord(dto: saved)
            if record.title.isEmpty || record.title.hasPrefix(" · ") {
                record = ReportRecord(
                    id: record.id,
                    category: .information,
                    title: draft.title,
                    summary: record.summary,
                    submittedAt: record.submittedAt,
                    status: record.status,
                    localReceiptNumber: record.localReceiptNumber
                )
            }
            reports.insert(record, at: 0)
            return record
        } catch let error as APIError {
            alertMessage = error.statusCode == 400 ? error.userMessage : "제보를 접수하지 못했습니다.\n잠시 후 다시 시도해주세요."
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return nil
    }

    /// 새 스터디 스팟을 제보한다. 이미 지도에 있는 장소면 안내하고 false를 돌려준다.
    func submitStudySpot(_ draft: StudySpotReportDraft) async -> Bool {
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let response = try await reportService.reportStudySpot(
                StudySpotReportRequest(
                    placeName: draft.placeName,
                    address: draft.address,
                    placeType: draft.placeType,
                    recommendationReason: draft.reason,
                    // 제보 사진 업로드 API가 없어 사진 주소는 아직 보내지 않는다
                    photoUrls: []
                )
            )
            if response.alreadyRegistered {
                alertMessage = "이미 지도에 등록된 장소예요.\n정보가 틀렸다면 장소 상세에서 ‘정보 오류 제보’를 이용해 주세요."
                return false
            }
            if let report = response.report {
                reports.insert(ReportRecord(dto: report), at: 0)
            }
            return true
        } catch let error as APIError {
            alertMessage = error.statusCode == 400 ? error.userMessage : "제보를 접수하지 못했습니다.\n잠시 후 다시 시도해주세요."
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return false
    }
}
