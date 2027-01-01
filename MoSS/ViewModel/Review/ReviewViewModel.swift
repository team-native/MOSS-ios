import Foundation

/// 장소 리뷰 조회와 내 리뷰 작성·수정·삭제·복구·신고를 담당한다.
@MainActor
final class ReviewViewModel: ObservableObject {
    @Published private(set) var placeReviews: [PlaceReview] = []
    @Published private(set) var reviewCount = 0
    @Published private(set) var averageRating: Double?
    @Published private(set) var noiseDistribution: NoiseDistributionDTO?
    @Published private(set) var myReviews: [PlaceReview] = []
    @Published private(set) var isLoading = false
    @Published private(set) var hasMorePlaceReviews = false
    @Published private(set) var isLoadingMorePlaceReviews = false
    @Published var alertMessage: String?

    private static let maxPhotoCount = 3
    private static let maxPhotoBytes = 10 * 1024 * 1024

    private let reviewService: ReviewServiceProtocol
    private var loadedPlaceID: String?
    private var placeReviewPage = 0
    private static let placeReviewPageSize = 20

    init(reviewService: ReviewServiceProtocol = ReviewService()) {
        self.reviewService = reviewService
    }

    // MARK: - 조회

    func loadPlaceReviews(placeId: String) async {
        if loadedPlaceID != placeId {
            placeReviews = []
            reviewCount = 0
            averageRating = nil
            noiseDistribution = nil
        }
        loadedPlaceID = placeId
        isLoading = true
        defer { isLoading = false }

        do {
            let response = try await reviewService.fetchPlaceReviews(placeId: placeId, page: 0, size: Self.placeReviewPageSize)
            placeReviews = makePlaceReviews(response, placeId: placeId)
            placeReviewPage = 0
            hasMorePlaceReviews = response.hasNext
            reviewCount = response.reviewCount
            averageRating = response.averageRating
            noiseDistribution = response.noiseDistribution
        } catch {
            alertMessage = "리뷰를 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    /// 리뷰 목록 끝에 닿으면 다음 페이지를 이어 붙인다.
    func loadMorePlaceReviews() async {
        guard hasMorePlaceReviews, !isLoadingMorePlaceReviews, let placeId = loadedPlaceID else { return }
        isLoadingMorePlaceReviews = true
        defer { isLoadingMorePlaceReviews = false }

        do {
            let nextPage = placeReviewPage + 1
            let response = try await reviewService.fetchPlaceReviews(placeId: placeId, page: nextPage, size: Self.placeReviewPageSize)
            // 불러오는 사이 다른 장소로 이동했으면 버린다
            guard loadedPlaceID == placeId else { return }
            let loadedIDs = Set(placeReviews.map(\.id))
            // 새 리뷰가 추가되면 페이지가 밀려 같은 리뷰가 다시 올 수 있다
            placeReviews += makePlaceReviews(response, placeId: placeId).filter { !loadedIDs.contains($0.id) }
            placeReviewPage = nextPage
            hasMorePlaceReviews = response.hasNext
        } catch {
            alertMessage = "리뷰를 더 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    private func makePlaceReviews(_ response: PlaceReviewsResponse, placeId: String) -> [PlaceReview] {
        let myReviewIDs = Set(myReviews.map(\.id))
        return response.reviews.map { dto in
            let review = PlaceReview(dto: dto, placeID: placeId)
            // 장소 리뷰 API에는 작성자 정보가 없어 내 리뷰 목록과 ID로 맞춰 본인 리뷰를 표시한다
            return myReviewIDs.contains(review.id) ? review.markedAsMine() : review
        }
    }

    func loadMyReviews() async {
        do {
            myReviews = try await reviewService.fetchMyReviews()
                .filter { $0.deletedAt == nil }
                .map { PlaceReview(dto: $0) }
        } catch {
            alertMessage = "내가 쓴 리뷰를 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    /// 체감 소음 분포를 퍼센트(0~100)로 바꾼다.
    func noisePercentages() -> (quiet: Int, normal: Int, talk: Int)? {
        guard let noiseDistribution else { return nil }
        let total = noiseDistribution.quiet + noiseDistribution.normal + noiseDistribution.talk
        guard total > 0 else { return (0, 0, 0) }
        // 서버가 비율(0~1)로 줄 수도, 개수로 줄 수도 있어 합계 기준으로 환산한다
        func percent(_ value: Double) -> Int { Int((value / total * 100).rounded()) }
        return (percent(noiseDistribution.quiet), percent(noiseDistribution.normal), percent(noiseDistribution.talk))
    }

    // MARK: - 작성·수정·삭제

    /// 사진이 있으면 먼저 올려 받은 URL을 함께 보낸다. (하나라도 실패하면 리뷰를 등록하지 않는다)
    func write(review: PlaceReview, placeId: String, photos: [Data] = []) async -> Bool {
        // 서버 제한: 리뷰 사진 최대 3장, 한 장 10MB
        guard photos.count <= Self.maxPhotoCount else {
            alertMessage = "사진은 최대 \(Self.maxPhotoCount)장까지 올릴 수 있어요."
            return false
        }
        guard photos.allSatisfy({ $0.count <= Self.maxPhotoBytes }) else {
            alertMessage = "10MB가 넘는 사진이 있어요.\n다른 사진을 골라주세요."
            return false
        }
        do {
            var photoURLs: [String] = []
            for (index, data) in photos.enumerated() {
                photoURLs.append(try await reviewService.uploadPhoto(fileName: "review-photo-\(index + 1).jpg", data: data))
            }
            let base = review.makeRequest()
            let request = ReviewRequest(
                rating: base.rating,
                noiseLevel: base.noiseLevel,
                content: base.content,
                photoUrls: base.photoUrls + photoURLs
            )
            _ = try await reviewService.writeReview(placeId: placeId, request)
            await loadMyReviews()
            await loadPlaceReviews(placeId: placeId)
            return true
        } catch let error as APIError {
            alertMessage = reviewErrorMessage(error, action: "작성")
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return false
    }

    func update(review: PlaceReview) async -> PlaceReview? {
        do {
            let updated = try await reviewService.updateReview(reviewId: review.id, review.makeRequest())
            await loadMyReviews()
            if let placeId = loadedPlaceID { await loadPlaceReviews(placeId: placeId) }
            return PlaceReview(dto: updated)
        } catch let error as APIError {
            alertMessage = reviewErrorMessage(error, action: "수정")
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return nil
    }

    /// 삭제한 시각을 반환한다. (7일 이내 복구 가능)
    func delete(reviewId: String) async -> Date? {
        do {
            let deleted = try await reviewService.deleteReview(reviewId: reviewId)
            removeLocally(reviewId: reviewId)
            return DateText.date(from: deleted.deletedAt) ?? Date()
        } catch let error as APIError {
            alertMessage = reviewErrorMessage(error, action: "삭제")
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return nil
    }

    func restore(reviewId: String) async -> Bool {
        do {
            _ = try await reviewService.restoreReview(reviewId: reviewId)
            await loadMyReviews()
            if let placeId = loadedPlaceID { await loadPlaceReviews(placeId: placeId) }
            return true
        } catch let error as APIError {
            alertMessage = reviewErrorMessage(error, action: "복구")
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return false
    }

    func report(reviewId: String, reasonText: String, detail: String) async -> Bool {
        do {
            _ = try await reviewService.reportReview(
                reviewId: reviewId,
                ReviewReportRequest(reason: ReviewReportReason(displayText: reasonText), detail: detail)
            )
            return true
        } catch let error as APIError {
            alertMessage = reviewErrorMessage(error, action: "신고")
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return false
    }

    private func removeLocally(reviewId: String) {
        placeReviews.removeAll { $0.id == reviewId }
        myReviews.removeAll { $0.id == reviewId }
    }

    private func reviewErrorMessage(_ error: APIError, action: String) -> String {
        switch error.statusCode {
        case 400, 409:
            // 서버가 수정 가능 시간·입력 조건 등 구체적인 사유를 알려준다
            return error.userMessage
        case 401:
            return "로그인 후 이용할 수 있어요."
        default:
            return "리뷰를 \(action)하지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }
}

private extension PlaceReview {
    func markedAsMine() -> PlaceReview {
        PlaceReview(
            id: id,
            author: "나",
            date: date,
            rating: rating,
            noise: noise,
            body: body,
            avatar: avatar,
            ownerReply: ownerReply,
            photoAssets: photoAssets,
            helpfulCount: helpfulCount,
            isMine: true,
            placeID: placeID,
            placeName: placeName,
            photoURLs: photoURLs
        )
    }
}
