import Foundation

/// 서버 제보 응답을 기존 화면 모델(ReportRecord)로 바꾼다.
extension ReportRecord {
    init(dto: ReportDTO) {
        let category: ReportCategory = dto.reportType == ReportType.studySpot.rawValue ? .spot : .information
        let placeName = dto.placeName ?? ""
        let title: String
        if category == .information, let issue = dto.issueType.flatMap(InfoErrorIssueType.init(rawValue:)) {
            // 상세 화면이 "장소명 · 항목" 형식의 제목에서 장소명과 항목을 나눠 쓴다
            title = "\(placeName) · \(issue.title)"
        } else {
            title = placeName
        }

        self.init(
            id: dto.id,
            category: category,
            title: title,
            summary: dto.content ?? dto.resultReason ?? "",
            submittedAt: "\(DateText.day(from: dto.createdAt)) 접수",
            status: ReportStatusText.title(for: dto.status),
            isLocalPreview: false,
            localReceiptNumber: dto.reportNumber
        )
    }
}
