import Foundation

enum ReviewAPI: Endpoint {
    case placeReviews(placeId: String, page: Int, size: Int)
    case write(placeId: String, ReviewRequest)
    case myReviews
    case update(reviewId: String, ReviewRequest)
    case delete(reviewId: String)
    case restore(reviewId: String)
    case report(reviewId: String, ReviewReportRequest)
    case uploadPhoto(fileName: String, data: Data)

    var path: String {
        switch self {
        case .placeReviews(let placeId, _, _), .write(let placeId, _): return "/review/places/\(placeId)"
        case .myReviews: return "/review/my"
        case .update(let reviewId, _), .delete(let reviewId): return "/review/\(reviewId)"
        case .restore(let reviewId): return "/review/\(reviewId)/restore"
        case .report(let reviewId, _): return "/review/\(reviewId)/reports"
        case .uploadPhoto: return "/review/photos"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .placeReviews, .myReviews: return .get
        case .write, .restore, .report, .uploadPhoto: return .post
        case .update: return .put
        case .delete: return .delete
        }
    }

    var body: Encodable? {
        switch self {
        case .write(_, let request), .update(_, let request): return request
        case .report(_, let request): return request
        default: return nil
        }
    }

    var multipartForm: MultipartFormData? {
        guard case .uploadPhoto(let fileName, let data) = self else { return nil }
        var form = MultipartFormData()
        form.files = [
            .init(name: "photo", fileName: fileName, mimeType: MultipartFormData.mimeType(for: fileName), data: data)
        ]
        return form
    }

    var queryItems: [URLQueryItem]? {
        guard case .placeReviews(_, let page, let size) = self else { return nil }
        return [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "size", value: String(size))
        ]
    }

    var requiresAuth: Bool {
        switch self {
        case .placeReviews: return false
        default: return true
        }
    }
}
