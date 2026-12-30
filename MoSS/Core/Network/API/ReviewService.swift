import Foundation

protocol ReviewServiceProtocol {
    func fetchPlaceReviews(placeId: String, page: Int, size: Int) async throws -> PlaceReviewsResponse
    func writeReview(placeId: String, _ request: ReviewRequest) async throws -> MyReviewDTO
    func fetchMyReviews() async throws -> [MyReviewDTO]
    func updateReview(reviewId: String, _ request: ReviewRequest) async throws -> MyReviewDTO
    func deleteReview(reviewId: String) async throws -> MyReviewDTO
    func restoreReview(reviewId: String) async throws -> MyReviewDTO
    func reportReview(reviewId: String, _ request: ReviewReportRequest) async throws -> ReviewReportResponse
}

final class ReviewService: ReviewServiceProtocol {
    private let network: NetworkServiceProtocol

    init(network: NetworkServiceProtocol = NetworkService.shared) {
        self.network = network
    }

    func fetchPlaceReviews(placeId: String, page: Int = 0, size: Int = 20) async throws -> PlaceReviewsResponse {
        try await network.requestData(ReviewAPI.placeReviews(placeId: placeId, page: page, size: size))
    }

    func writeReview(placeId: String, _ request: ReviewRequest) async throws -> MyReviewDTO {
        try await network.requestData(ReviewAPI.write(placeId: placeId, request))
    }

    func fetchMyReviews() async throws -> [MyReviewDTO] {
        try await network.requestData(ReviewAPI.myReviews)
    }

    func updateReview(reviewId: String, _ request: ReviewRequest) async throws -> MyReviewDTO {
        try await network.requestData(ReviewAPI.update(reviewId: reviewId, request))
    }

    func deleteReview(reviewId: String) async throws -> MyReviewDTO {
        try await network.requestData(ReviewAPI.delete(reviewId: reviewId))
    }

    func restoreReview(reviewId: String) async throws -> MyReviewDTO {
        try await network.requestData(ReviewAPI.restore(reviewId: reviewId))
    }

    func reportReview(reviewId: String, _ request: ReviewReportRequest) async throws -> ReviewReportResponse {
        try await network.requestData(ReviewAPI.report(reviewId: reviewId, request))
    }
}
