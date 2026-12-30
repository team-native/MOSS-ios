import Foundation

extension MerchantReviewRecord {
    /// 리뷰 응답에 작성자 정보가 없어 익명으로 표시한다.
    init(dto: BusinessReviewDTO) {
        self.init(
            id: dto.id,
            author: "MoSS 사용자",
            date: DateText.day(from: dto.createdAt),
            rating: String(format: "%.1f", dto.rating),
            body: dto.content,
            hasPhoto: !(dto.photoUrls ?? []).isEmpty,
            reply: dto.reply?.content
        )
    }
}

extension MerchantEventRecord {
    init(dto: PlaceEventDTO) {
        let startDate = DateText.date(from: dto.startDate) ?? Date()
        let endDate = DateText.date(from: dto.endDate) ?? startDate
        self.init(
            id: dto.id,
            title: dto.title,
            startDate: startDate,
            endDate: endDate,
            timeRange: Self.timeRangeText(for: dto.targetTimeSlots ?? []),
            details: dto.rejectionReason.map { "반려 사유: \($0)" } ?? (dto.content ?? ""),
            status: Self.status(for: dto, endDate: endDate)
        )
    }

    func makeRequest() -> PlaceEventRequest {
        PlaceEventRequest(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            startDate: DateText.requestDay(from: startDate),
            endDate: DateText.requestDay(from: endDate),
            targetTimeSlots: Self.timeSlots(from: timeRange),
            content: details.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    /// 승인 전이거나 수정 승인을 기다리는 이벤트는 승인 대기로, 끝난 이벤트는 종료로 본다.
    private static func status(for dto: PlaceEventDTO, endDate: Date) -> MerchantEventStatus {
        let today = Calendar.current.startOfDay(for: Date())
        if Calendar.current.startOfDay(for: endDate) < today { return .ended }
        let serverStatus = dto.status?.uppercased() ?? ""
        if dto.revisionPending == true || serverStatus.contains("PENDING") || serverStatus.contains("REVIEW") {
            return .pending
        }
        return .ongoing
    }

    private static func timeRangeText(for slots: [String]) -> String {
        let titles = slots.compactMap { EventTimeSlot(rawValue: $0) }.map { slot -> String in
            switch slot {
            case .morning: return "오전"
            case .afternoon: return "오후"
            case .evening: return "저녁"
            case .lateNight: return "심야"
            }
        }
        return titles.isEmpty ? "전체 시간" : titles.joined(separator: "·")
    }

    /// 화면의 시간 문구(예: "평일 21:00–24:00", "오전·심야")를 서버 시간대 값으로 바꾼다.
    private static func timeSlots(from text: String) -> [EventTimeSlot] {
        var slots: [EventTimeSlot] = []
        if text.contains("오전") { slots.append(.morning) }
        if text.contains("오후") { slots.append(.afternoon) }
        if text.contains("저녁") { slots.append(.evening) }
        if text.contains("심야") { slots.append(.lateNight) }
        if !slots.isEmpty { return slots }

        guard let hourText = text.split(whereSeparator: { !$0.isNumber && $0 != ":" })
            .first(where: { $0.contains(":") })?
            .split(separator: ":").first,
            let hour = Int(hourText) else {
            return EventTimeSlot.allCases
        }
        switch hour {
        case 5..<12: return [.morning]
        case 12..<18: return [.afternoon]
        case 18..<22: return [.evening]
        default: return [.lateNight]
        }
    }
}
