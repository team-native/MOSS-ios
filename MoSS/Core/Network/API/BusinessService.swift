import Foundation

protocol BusinessServiceProtocol {
    func submitVerification(_ request: BusinessVerificationRequest) async throws -> BusinessVerificationDTO
    func fetchMyVerification() async throws -> BusinessVerificationDTO

    func fetchMyPlaceIds() async throws -> [String]
    func fetchDashboard(placeId: String) async throws -> BusinessDashboardDTO
    func fetchPlace(placeId: String) async throws -> BusinessPlaceDTO
    func updatePlace(placeId: String, _ request: BusinessPlaceUpdateRequest) async throws -> BusinessPlaceDTO
    func updateVisibility(placeId: String, isPublic: Bool) async throws -> Bool

    func fetchPhotos(placeId: String) async throws -> PlacePhotosResponse
    func addPhoto(placeId: String, fileName: String, data: Data) async throws -> PlacePhotoDTO
    func setRepresentativePhoto(placeId: String, fileName: String, data: Data) async throws -> PlacePhotoDTO
    func deletePhoto(placeId: String, photoId: String) async throws

    func fetchProducts(placeId: String) async throws -> [ProductDTO]
    func createProduct(placeId: String, _ request: ProductRequest) async throws -> ProductDTO
    func updateProduct(placeId: String, productId: String, _ request: ProductRequest) async throws -> ProductDTO
    func deleteProduct(placeId: String, productId: String) async throws

    func fetchEvents(placeId: String) async throws -> [PlaceEventDTO]
    func createEvent(placeId: String, _ request: PlaceEventRequest) async throws -> PlaceEventDTO
    func updateEvent(placeId: String, eventId: String, _ request: PlaceEventRequest) async throws -> PlaceEventDTO
    func deleteEvent(placeId: String, eventId: String) async throws

    func fetchReviews(placeId: String?, filter: BusinessReviewFilter, page: Int, size: Int) async throws -> BusinessReviewsResponse
    func createReply(reviewId: String, content: String) async throws -> ReviewReplyDTO
    func updateReply(reviewId: String, content: String) async throws -> ReviewReplyDTO
    func deleteReply(reviewId: String) async throws
}

final class BusinessService: BusinessServiceProtocol {
    private let network: NetworkServiceProtocol

    init(network: NetworkServiceProtocol = NetworkService.shared) {
        self.network = network
    }

    // MARK: - 사업자 인증

    func submitVerification(_ request: BusinessVerificationRequest) async throws -> BusinessVerificationDTO {
        try await network.requestData(BusinessAPI.submitVerification(request))
    }

    func fetchMyVerification() async throws -> BusinessVerificationDTO {
        try await network.requestData(BusinessAPI.myVerification)
    }

    // MARK: - 매장

    func fetchMyPlaceIds() async throws -> [String] {
        let response: MyBusinessPlacesResponse = try await network.requestData(BusinessAPI.myPlaces)
        return response.placeIds
    }

    func fetchDashboard(placeId: String) async throws -> BusinessDashboardDTO {
        try await network.requestData(BusinessAPI.dashboard(placeId: placeId))
    }

    func fetchPlace(placeId: String) async throws -> BusinessPlaceDTO {
        try await network.requestData(BusinessAPI.place(placeId: placeId))
    }

    func updatePlace(placeId: String, _ request: BusinessPlaceUpdateRequest) async throws -> BusinessPlaceDTO {
        try await network.requestData(BusinessAPI.updatePlace(placeId: placeId, request))
    }

    /// 변경된 공개 여부를 반환한다.
    func updateVisibility(placeId: String, isPublic: Bool) async throws -> Bool {
        try await network.requestData(BusinessAPI.updateVisibility(placeId: placeId, VisibilityRequest(publiclyVisible: isPublic)))
    }

    // MARK: - 사진

    func fetchPhotos(placeId: String) async throws -> PlacePhotosResponse {
        try await network.requestData(BusinessAPI.photos(placeId: placeId))
    }

    func addPhoto(placeId: String, fileName: String, data: Data) async throws -> PlacePhotoDTO {
        try await network.requestData(BusinessAPI.addPhoto(placeId: placeId, fileName: fileName, data: data))
    }

    func setRepresentativePhoto(placeId: String, fileName: String, data: Data) async throws -> PlacePhotoDTO {
        try await network.requestData(BusinessAPI.setRepresentativePhoto(placeId: placeId, fileName: fileName, data: data))
    }

    func deletePhoto(placeId: String, photoId: String) async throws {
        try await network.requestVoid(BusinessAPI.deletePhoto(placeId: placeId, photoId: photoId))
    }

    // MARK: - 상품

    func fetchProducts(placeId: String) async throws -> [ProductDTO] {
        try await network.requestData(BusinessAPI.products(placeId: placeId))
    }

    func createProduct(placeId: String, _ request: ProductRequest) async throws -> ProductDTO {
        try await network.requestData(BusinessAPI.createProduct(placeId: placeId, request))
    }

    func updateProduct(placeId: String, productId: String, _ request: ProductRequest) async throws -> ProductDTO {
        try await network.requestData(BusinessAPI.updateProduct(placeId: placeId, productId: productId, request))
    }

    func deleteProduct(placeId: String, productId: String) async throws {
        try await network.requestVoid(BusinessAPI.deleteProduct(placeId: placeId, productId: productId))
    }

    // MARK: - 이벤트

    func fetchEvents(placeId: String) async throws -> [PlaceEventDTO] {
        try await network.requestData(BusinessAPI.events(placeId: placeId))
    }

    func createEvent(placeId: String, _ request: PlaceEventRequest) async throws -> PlaceEventDTO {
        try await network.requestData(BusinessAPI.createEvent(placeId: placeId, request))
    }

    func updateEvent(placeId: String, eventId: String, _ request: PlaceEventRequest) async throws -> PlaceEventDTO {
        try await network.requestData(BusinessAPI.updateEvent(placeId: placeId, eventId: eventId, request))
    }

    func deleteEvent(placeId: String, eventId: String) async throws {
        try await network.requestVoid(BusinessAPI.deleteEvent(placeId: placeId, eventId: eventId))
    }

    // MARK: - 리뷰 답글

    func fetchReviews(placeId: String?, filter: BusinessReviewFilter = .all, page: Int = 0, size: Int = 20) async throws -> BusinessReviewsResponse {
        try await network.requestData(BusinessAPI.reviews(placeId: placeId, filter: filter, page: page, size: size))
    }

    func createReply(reviewId: String, content: String) async throws -> ReviewReplyDTO {
        try await network.requestData(BusinessAPI.createReply(reviewId: reviewId, ReviewReplyRequest(content: content)))
    }

    func updateReply(reviewId: String, content: String) async throws -> ReviewReplyDTO {
        try await network.requestData(BusinessAPI.updateReply(reviewId: reviewId, ReviewReplyRequest(content: content)))
    }

    func deleteReply(reviewId: String) async throws {
        try await network.requestVoid(BusinessAPI.deleteReply(reviewId: reviewId))
    }
}
