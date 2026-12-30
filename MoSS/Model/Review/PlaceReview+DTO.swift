import Foundation

/// 서버 리뷰 응답을 기존 화면 모델(PlaceReview)로 바꾼다.
extension PlaceReview {
    /// 리뷰 작성자 정보는 API에서 내려오지 않아 익명으로 표시한다.
    static let anonymousAuthor = "MoSS 사용자"
    static let defaultAvatar = "MockProfile"

    init(dto: PlaceReviewDTO, placeID: String) {
        self.init(
            id: dto.id,
            author: PlaceReview.anonymousAuthor,
            date: DateText.day(from: dto.createdAt),
            rating: String(format: "%.1f", dto.rating),
            noise: NoiseLevel(serverValue: dto.noiseLevel)?.title ?? "",
            body: dto.content,
            avatar: PlaceReview.defaultAvatar,
            ownerReply: dto.businessReply?.content,
            photoAssets: [],
            helpfulCount: 0,
            isMine: false,
            placeID: placeID,
            photoURLs: dto.photoUrls ?? []
        )
    }

    init(dto: MyReviewDTO) {
        self.init(
            id: dto.id,
            author: "나",
            date: DateText.day(from: dto.createdAt),
            rating: String(format: "%.1f", dto.rating),
            noise: NoiseLevel(serverValue: dto.noiseLevel)?.title ?? "",
            body: dto.content,
            avatar: PlaceReview.defaultAvatar,
            ownerReply: nil,
            photoAssets: [],
            helpfulCount: 0,
            isMine: true,
            placeID: dto.placeId,
            placeName: dto.placeName,
            photoURLs: dto.photoUrls ?? []
        )
    }

    /// 수정 요청 바디. 별점은 "4.5"처럼 문자열로 들고 있어서 숫자로 바꾼다.
    func makeRequest() -> ReviewRequest {
        ReviewRequest(
            rating: min(max(Double(rating) ?? 5, 0.5), 5),
            noiseLevel: NoiseLevel(displayText: noise),
            content: body,
            photoUrls: photoURLs
        )
    }
}
