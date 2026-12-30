import Foundation

protocol PlaceServiceProtocol {
    func fetchNearbyPlaces(latitude: Double, longitude: Double, radiusMeters: Int?) async throws -> NearbyPlacesResponse
    func fetchPlaceDetail(placeId: String, latitude: Double?, longitude: Double?) async throws -> PlaceDetailDTO
    func fetchEvents(placeId: String) async throws -> [PlaceEventDTO]
    func fetchPhotos(placeId: String) async throws -> PlacePhotosResponse
    func fetchProducts(placeId: String) async throws -> [ProductDTO]
}

final class PlaceService: PlaceServiceProtocol {
    private let network: NetworkServiceProtocol

    init(network: NetworkServiceProtocol = NetworkService.shared) {
        self.network = network
    }

    func fetchNearbyPlaces(latitude: Double, longitude: Double, radiusMeters: Int?) async throws -> NearbyPlacesResponse {
        try await network.requestData(PlaceAPI.nearby(latitude: latitude, longitude: longitude, radiusMeters: radiusMeters))
    }

    func fetchPlaceDetail(placeId: String, latitude: Double?, longitude: Double?) async throws -> PlaceDetailDTO {
        try await network.requestData(PlaceAPI.detail(placeId: placeId, latitude: latitude, longitude: longitude))
    }

    func fetchEvents(placeId: String) async throws -> [PlaceEventDTO] {
        try await network.requestData(PlaceAPI.events(placeId: placeId))
    }

    func fetchPhotos(placeId: String) async throws -> PlacePhotosResponse {
        try await network.requestData(PlaceAPI.photos(placeId: placeId))
    }

    func fetchProducts(placeId: String) async throws -> [ProductDTO] {
        try await network.requestData(PlaceAPI.products(placeId: placeId))
    }
}
