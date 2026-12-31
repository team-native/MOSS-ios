import Foundation

/// 사업자(업주) 전용 API
enum BusinessAPI: Endpoint {
    case submitVerification(BusinessVerificationRequest)
    case myVerification

    case myPlaces
    case dashboard(placeId: String)
    case place(placeId: String)
    case updatePlace(placeId: String, BusinessPlaceUpdateRequest)
    case updateVisibility(placeId: String, VisibilityRequest)

    case photos(placeId: String)
    case addPhoto(placeId: String, fileName: String, data: Data)
    case setRepresentativePhoto(placeId: String, fileName: String, data: Data)
    case deletePhoto(placeId: String, photoId: String)

    case products(placeId: String)
    case createProduct(placeId: String, ProductRequest)
    case updateProduct(placeId: String, productId: String, ProductRequest)
    case deleteProduct(placeId: String, productId: String)

    case events(placeId: String)
    case createEvent(placeId: String, PlaceEventRequest)
    case updateEvent(placeId: String, eventId: String, PlaceEventRequest)
    case deleteEvent(placeId: String, eventId: String)

    case reviews(placeId: String?, filter: BusinessReviewFilter, page: Int, size: Int)
    case createReply(reviewId: String, ReviewReplyRequest)
    case updateReply(reviewId: String, ReviewReplyRequest)
    case deleteReply(reviewId: String)

    var path: String {
        switch self {
        case .submitVerification: return "/business/verification"
        case .myVerification: return "/business/verification/me"
        case .myPlaces: return "/business/places/me"
        case .dashboard(let placeId): return "/business/places/\(placeId)/dashboard"
        case .place(let placeId), .updatePlace(let placeId, _): return "/business/places/\(placeId)"
        case .updateVisibility(let placeId, _): return "/business/places/\(placeId)/visibility"
        case .photos(let placeId), .addPhoto(let placeId, _, _): return "/business/places/\(placeId)/photos"
        case .setRepresentativePhoto(let placeId, _, _): return "/business/places/\(placeId)/photos/representative"
        case .deletePhoto(let placeId, let photoId): return "/business/places/\(placeId)/photos/\(photoId)"
        case .products(let placeId), .createProduct(let placeId, _): return "/business/places/\(placeId)/products"
        case .updateProduct(let placeId, let productId, _), .deleteProduct(let placeId, let productId):
            return "/business/places/\(placeId)/products/\(productId)"
        case .events(let placeId), .createEvent(let placeId, _): return "/business/places/\(placeId)/events"
        case .updateEvent(let placeId, let eventId, _), .deleteEvent(let placeId, let eventId):
            return "/business/places/\(placeId)/events/\(eventId)"
        case .reviews: return "/business/reviews"
        case .createReply(let reviewId, _), .updateReply(let reviewId, _), .deleteReply(let reviewId):
            return "/business/reviews/\(reviewId)/reply"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .myVerification, .myPlaces, .dashboard, .place, .photos, .products, .events, .reviews:
            return .get
        case .submitVerification, .addPhoto, .createProduct, .createEvent, .createReply:
            return .post
        case .updatePlace, .setRepresentativePhoto, .updateProduct, .updateEvent, .updateReply:
            return .put
        case .updateVisibility:
            return .patch
        case .deletePhoto, .deleteProduct, .deleteEvent, .deleteReply:
            return .delete
        }
    }

    var body: Encodable? {
        switch self {
        case .updatePlace(_, let request): return request
        case .updateVisibility(_, let request): return request
        case .createProduct(_, let request), .updateProduct(_, _, let request): return request
        case .createEvent(_, let request), .updateEvent(_, _, let request): return request
        case .createReply(_, let request), .updateReply(_, let request): return request
        default: return nil
        }
    }

    var multipartForm: MultipartFormData? {
        switch self {
        case .submitVerification(let request):
            var form = MultipartFormData()
            form.fields = [
                ("registrationNumber", request.registrationNumber),
                ("representativeName", request.representativeName),
                ("openingDate", request.openingDate),
                ("privacyConsent", String(request.privacyConsent))
            ]
            form.files = [
                .init(
                    name: "certificate",
                    fileName: request.certificateFileName,
                    mimeType: MultipartFormData.mimeType(for: request.certificateFileName),
                    data: request.certificateData
                )
            ]
            return form
        case .addPhoto(_, let fileName, let data), .setRepresentativePhoto(_, let fileName, let data):
            var form = MultipartFormData()
            form.files = [
                .init(name: "photo", fileName: fileName, mimeType: MultipartFormData.mimeType(for: fileName), data: data)
            ]
            return form
        default:
            return nil
        }
    }

    var queryItems: [URLQueryItem]? {
        guard case .reviews(let placeId, let filter, let page, let size) = self else { return nil }
        // 매장 ID를 모르면 생략해 서버가 업주 매장을 고르도록 한다.
        let placeItem = placeId.map { [URLQueryItem(name: "placeId", value: $0)] } ?? []
        return placeItem + [
            URLQueryItem(name: "filter", value: filter.rawValue),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "size", value: String(size))
        ]
    }

    var requiresAuth: Bool { true }
}
