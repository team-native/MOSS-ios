import Foundation

protocol FavoriteServiceProtocol {
    func fetchFavorites(latitude: Double, longitude: Double) async throws -> [PlaceSummaryDTO]
    func addFavorite(placeId: String) async throws -> FavoriteStatusResponse
    func removeFavorite(placeId: String) async throws -> FavoriteStatusResponse
    func restoreFavorite(placeId: String) async throws -> FavoriteStatusResponse
}

final class FavoriteService: FavoriteServiceProtocol {
    private let network: NetworkServiceProtocol

    init(network: NetworkServiceProtocol = NetworkService.shared) {
        self.network = network
    }

    func fetchFavorites(latitude: Double, longitude: Double) async throws -> [PlaceSummaryDTO] {
        let response: FavoritePlacesResponse = try await network.requestData(
            FavoriteAPI.list(latitude: latitude, longitude: longitude)
        )
        return response.places
    }

    func addFavorite(placeId: String) async throws -> FavoriteStatusResponse {
        try await network.requestData(FavoriteAPI.add(placeId: placeId))
    }

    func removeFavorite(placeId: String) async throws -> FavoriteStatusResponse {
        try await network.requestData(FavoriteAPI.remove(placeId: placeId))
    }

    func restoreFavorite(placeId: String) async throws -> FavoriteStatusResponse {
        try await network.requestData(FavoriteAPI.restore(placeId: placeId))
    }
}
