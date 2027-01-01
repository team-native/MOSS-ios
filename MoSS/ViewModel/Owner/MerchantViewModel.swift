import Foundation

/// 사업자 화면의 리뷰·답글·리뷰 신고·이벤트·매장 관리를 담당한다.
@MainActor
final class MerchantViewModel: ObservableObject {
    /// 서버에서 불러오기 전에는 nil이며, 그동안 화면은 샘플 데이터를 보여준다.
    @Published private(set) var reviews: [MerchantReviewRecord]?
    @Published private(set) var events: [MerchantEventRecord]?
    @Published private(set) var verification: BusinessVerificationDTO?
    @Published var place: BusinessPlaceDTO?
    @Published var dashboard: BusinessDashboardDTO?
    @Published var products: [MerchantMenuItem]?
    /// 사업자 홈 알림 버튼에 보여줄 읽지 않은 알림 요약
    @Published var notificationSummary: String?
    @Published private(set) var unreadNotificationCount = 0
    @Published var alertMessage: String?
    @Published private(set) var hasMoreReviews = false
    @Published private(set) var isLoadingMoreReviews = false
    /// 리뷰 탭 필터(전체·미답변·답변완료). 서버에서 걸러 받는다.
    @Published private(set) var reviewFilter: BusinessReviewFilter = .all

    /// 지금까지 불러온 리뷰의 마지막 페이지
    private var reviewPage = 0
    private static let reviewPageSize = 20

    /// 업주 매장 ID. 매장 목록 API가 없어 리뷰 응답의 placeId로 알아낸다.
    private(set) var placeId: String?

    // 매장 관리 기능(MerchantViewModel+Store)에서도 쓴다
    let businessService: BusinessServiceProtocol
    private let reviewService: ReviewServiceProtocol

    init(
        placeId: String? = nil,
        businessService: BusinessServiceProtocol = BusinessService(),
        reviewService: ReviewServiceProtocol = ReviewService()
    ) {
        self.placeId = placeId
        self.businessService = businessService
        self.reviewService = reviewService
    }

    func load() async {
        await loadVerification()
        await loadMyPlace()
        await loadReviews()
        await loadEvents()
        await loadStore()
        await loadNotifications()
    }

    func loadNotifications() async {
        guard let response = try? await NotificationService().fetchNotifications(unreadOnly: true, page: 0, size: 3) else { return }
        unreadNotificationCount = response.unreadCount
        guard response.unreadCount > 0 else {
            notificationSummary = "새로운 매장 알림이 없어요."
            return
        }
        let titles = response.notifications.map { "• \($0.title)" }.joined(separator: "\n")
        notificationSummary = "읽지 않은 알림이 \(response.unreadCount)개 있어요.\n\(titles)"
    }

    /// 알림 요약을 확인하면 모두 읽음 처리한다. 실패하면 표시를 그대로 두고 다음에 다시 시도한다.
    func markNotificationsAsRead() async {
        guard unreadNotificationCount > 0 else { return }
        guard (try? await NotificationService().markAllAsRead()) != nil else { return }
        unreadNotificationCount = 0
        notificationSummary = "새로운 매장 알림이 없어요."
    }

    /// 업주 매장 ID를 먼저 알아 둔다. 리뷰가 없는 매장도 매장 정보를 불러올 수 있게 한다.
    func loadMyPlace() async {
        guard placeId == nil else { return }
        // 인증 승인 전이거나 업주가 아니면 실패하므로, 그때는 리뷰 응답의 placeId로 대신한다
        placeId = try? await businessService.fetchMyPlaceIds().first
    }

    func loadVerification() async {
        // 신청 내역이 없으면 404가 오므로 알림 없이 넘어간다
        verification = try? await businessService.fetchMyVerification()
    }

    func submitVerification(_ request: BusinessVerificationRequest) async -> Bool {
        do {
            verification = try await businessService.submitVerification(request)
            return true
        } catch let error as APIError {
            switch error.statusCode {
            case 400: alertMessage = error.userMessage
            case 403: alertMessage = "사업자 계정만 인증을 신청할 수 있어요."
            case 409: alertMessage = "이미 신청한 인증이 있어요.\n보완 요청을 받은 경우에만 다시 신청할 수 있어요."
            default: alertMessage = "인증 신청을 보내지 못했습니다.\n잠시 후 다시 시도해주세요."
            }
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return false
    }

    // MARK: - 리뷰·답글

    /// 답글 저장 뒤에도 보던 위치가 유지되도록 이미 불러온 페이지까지 다시 불러온다.
    func loadReviews() async {
        var loaded: [MerchantReviewRecord] = []
        var lastPage = 0
        var hasNext = false
        do {
            for page in 0...reviewPage {
                let response = try await businessService.fetchReviews(placeId: placeId, filter: reviewFilter, page: page, size: Self.reviewPageSize)
                placeId = response.placeId
                loaded += response.reviews.map(MerchantReviewRecord.init(dto:))
                lastPage = page
                hasNext = response.hasNext
                if !hasNext { break }
            }
            reviews = loaded.uniquedByID()
            reviewPage = lastPage
            hasMoreReviews = hasNext
        } catch {
            // 업주 계정이 아니거나 매장이 연결되지 않았으면 샘플 화면을 유지한다
        }
    }

    /// 필터를 바꾸면 첫 페이지부터 다시 불러온다
    func changeReviewFilter(_ filter: BusinessReviewFilter) async {
        guard filter != reviewFilter else { return }
        reviewFilter = filter
        reviewPage = 0
        hasMoreReviews = false
        await loadReviews()
    }

    /// 리뷰 목록 끝에 닿으면 다음 페이지를 이어 붙인다.
    func loadMoreReviews() async {
        guard hasMoreReviews, !isLoadingMoreReviews, let current = reviews else { return }
        isLoadingMoreReviews = true
        defer { isLoadingMoreReviews = false }

        do {
            let nextPage = reviewPage + 1
            let response = try await businessService.fetchReviews(placeId: placeId, filter: reviewFilter, page: nextPage, size: Self.reviewPageSize)
            reviews = (current + response.reviews.map(MerchantReviewRecord.init(dto:))).uniquedByID()
            reviewPage = nextPage
            hasMoreReviews = response.hasNext
        } catch {
            alertMessage = "리뷰를 더 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    /// 답글이 없으면 새로 등록하고, 있으면 수정한다. 빈 내용이면 삭제한다.
    @discardableResult
    func saveReply(reviewId: String, content: String) async -> Bool {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasReply = reviews?.first(where: { $0.id == reviewId })?.reply != nil
        do {
            if trimmed.isEmpty {
                guard hasReply else { return true }
                try await businessService.deleteReply(reviewId: reviewId)
            } else if hasReply {
                _ = try await businessService.updateReply(reviewId: reviewId, content: trimmed)
            } else {
                _ = try await businessService.createReply(reviewId: reviewId, content: trimmed)
            }
            await loadReviews()
            return true
        } catch let error as APIError {
            alertMessage = replyErrorMessage(error)
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return false
    }

    /// 접수 번호를 반환한다.
    func reportReview(reviewId: String, reasonText: String, detail: String) async -> String? {
        let request = ReviewReportRequest(reason: ReviewReportReason(displayText: reasonText), detail: detail)
        do {
            return try await reviewService.reportReview(reviewId: reviewId, request).reportNumber
        } catch let error as APIError {
            alertMessage = error.statusCode == 409 ? "이미 신고한 리뷰예요." : "신고를 접수하지 못했습니다.\n잠시 후 다시 시도해주세요."
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return nil
    }

    // MARK: - 이벤트

    func loadEvents() async {
        guard let placeId else { return }
        do {
            events = try await businessService.fetchEvents(placeId: placeId).map(MerchantEventRecord.init(dto:))
        } catch {
            alertMessage = "이벤트 목록을 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    func createEvent(_ event: MerchantEventRecord) async -> Bool {
        guard let placeId = requirePlaceId() else { return false }
        return await performEventChange {
            _ = try await self.businessService.createEvent(placeId: placeId, event.makeRequest())
        }
    }

    func updateEvent(_ event: MerchantEventRecord) async -> Bool {
        guard let placeId = requirePlaceId() else { return false }
        return await performEventChange {
            _ = try await self.businessService.updateEvent(placeId: placeId, eventId: event.id, event.makeRequest())
        }
    }

    func deleteEvent(eventId: String) async -> Bool {
        guard let placeId = requirePlaceId() else { return false }
        return await performEventChange {
            try await self.businessService.deleteEvent(placeId: placeId, eventId: eventId)
        }
    }

    private func performEventChange(_ change: () async throws -> Void) async -> Bool {
        do {
            try await change()
            await loadEvents()
            return true
        } catch let error as APIError {
            // 주간 등록 횟수 초과·기간 오류 등은 서버 메시지를 그대로 보여준다
            alertMessage = [400, 409].contains(error.statusCode ?? 0) ? error.userMessage : "이벤트를 저장하지 못했습니다.\n잠시 후 다시 시도해주세요."
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return false
    }

    func requirePlaceId() -> String? {
        guard let placeId else {
            alertMessage = "연결된 매장 정보를 찾지 못했어요.\n사업자 인증이 승인된 뒤 다시 시도해주세요."
            return nil
        }
        return placeId
    }

    private func replyErrorMessage(_ error: APIError) -> String {
        switch error.statusCode {
        case 403: return "답글 수정 가능 기간이 지났거나 권한이 없어요."
        case 409: return "이미 답글이 등록된 리뷰예요."
        default: return "답글을 저장하지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }
}

private extension Array where Element == MerchantReviewRecord {
    /// 새 리뷰가 추가되면 페이지가 밀려 같은 리뷰가 다시 올 수 있어 처음 것만 남긴다
    func uniquedByID() -> [MerchantReviewRecord] {
        var seen = Set<String>()
        return filter { seen.insert($0.id).inserted }
    }
}
