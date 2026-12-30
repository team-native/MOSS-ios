import Foundation

/// 장소 검색과 최근 검색어를 담당한다.
@MainActor
final class SearchViewModel: ObservableObject {
    struct RecentSearch: Identifiable, Equatable {
        let id: String
        let query: String
    }

    @Published private(set) var results: [Place] = []
    @Published private(set) var recentSearches: [RecentSearch] = []
    @Published private(set) var isSearching = false
    @Published private(set) var hasSearched = false
    @Published var alertMessage: String?

    private let searchService: SearchServiceProtocol
    private let tokenStorage: TokenStorage
    private let locationManager: LocationManager

    init(
        searchService: SearchServiceProtocol = SearchService(),
        tokenStorage: TokenStorage = .shared,
        locationManager: LocationManager = .shared
    ) {
        self.searchService = searchService
        self.tokenStorage = tokenStorage
        self.locationManager = locationManager
    }

    /// 검색 API는 회원 전용이라 비회원은 주변 장소 목록에서 이름으로만 찾는다.
    private var canUseServerSearch: Bool { tokenStorage.hasToken }

    func search(
        text: String,
        noiseText: String,
        distanceMeters: Int?,
        maxPrice: Int,
        amenities: Set<String>,
        sortText: String,
        fallbackPlaces: [Place]
    ) async {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard canUseServerSearch else {
            results = query.isEmpty ? fallbackPlaces : fallbackPlaces.filter {
                $0.name.localizedCaseInsensitiveContains(query) || $0.address.localizedCaseInsensitiveContains(query)
            }
            hasSearched = true
            return
        }

        // 검색어는 필수이며 특수문자는 서버에서 제외한다
        guard !query.isEmpty else {
            results = []
            hasSearched = false
            return
        }

        isSearching = true
        defer { isSearching = false }

        let coordinate = await locationManager.currentCoordinate()
        let searchQuery = PlaceSearchQuery(
            query: String(query.prefix(100)),
            maxPrice: min(maxPrice, 20_000),
            noiseLevel: NoiseLevel(displayText: noiseText),
            distance: distanceMeters,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            facilities: amenities.compactMap(Facility.init(displayText:)),
            sort: PlaceSearchSort(displayText: sortText)
        )

        do {
            results = try await searchService.searchPlaces(searchQuery).map { Place(dto: $0) }
            hasSearched = true
            await loadRecentSearches()
        } catch let error as APIError {
            results = []
            alertMessage = error.statusCode == 400 ? error.userMessage : "검색 결과를 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        } catch {
            results = []
            alertMessage = APIError.unknown.userMessage
        }
    }

    func loadRecentSearches() async {
        guard canUseServerSearch else { return }
        if let items = try? await searchService.fetchRecentSearches() {
            recentSearches = items.map { RecentSearch(id: $0.id, query: $0.query) }
        }
    }

    func deleteRecentSearch(query: String) async {
        guard let item = recentSearches.first(where: { $0.query == query }) else { return }
        do {
            try await searchService.deleteRecentSearch(searchId: item.id)
            recentSearches.removeAll { $0.id == item.id }
        } catch {
            alertMessage = "최근 검색어를 삭제하지 못했습니다."
        }
    }
}
