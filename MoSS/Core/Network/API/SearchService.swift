import Foundation

protocol SearchServiceProtocol {
    func searchPlaces(_ query: PlaceSearchQuery) async throws -> [PlaceSummaryDTO]
    func fetchRecentSearches() async throws -> [RecentSearchDTO]
    func deleteRecentSearch(searchId: String) async throws
    func deleteAllRecentSearches() async throws
}

final class SearchService: SearchServiceProtocol {
    private let network: NetworkServiceProtocol

    init(network: NetworkServiceProtocol = NetworkService.shared) {
        self.network = network
    }

    func searchPlaces(_ query: PlaceSearchQuery) async throws -> [PlaceSummaryDTO] {
        let response: PlaceSearchResponse = try await network.requestData(SearchAPI.places(query))
        return response.places
    }

    func fetchRecentSearches() async throws -> [RecentSearchDTO] {
        try await network.requestData(SearchAPI.recent)
    }

    func deleteRecentSearch(searchId: String) async throws {
        try await network.requestVoid(SearchAPI.deleteRecent(searchId: searchId))
    }

    func deleteAllRecentSearches() async throws {
        try await network.requestVoid(SearchAPI.deleteAllRecent)
    }
}
