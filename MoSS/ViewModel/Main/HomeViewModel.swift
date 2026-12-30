import Foundation

/// 홈(주변 장소)·장소 상세·찜 목록의 서버 데이터를 관리한다.
@MainActor
final class HomeViewModel: ObservableObject {
    @Published private(set) var places: [Place] = []
    @Published private(set) var favoritePlaces: [Place] = []
    @Published private(set) var placeDetail: PlaceDetailDTO?
    @Published private(set) var placeEvents: [PlaceEventDTO] = []
    @Published private(set) var isLoadingPlaces = false
    @Published private(set) var locationTitle = "현재 위치에서 찾는 중"
    @Published var alertMessage: String?

    private(set) var coordinate = Coordinate.fallback

    private let placeService: PlaceServiceProtocol
    private let favoriteService: FavoriteServiceProtocol
    private let profileService: ProfileServiceProtocol
    private let locationManager: LocationManager
    /// 5초 안에 다시 찜하면 새로 추가하지 않고 되돌리기 API를 쓴다.
    private var recentlyRemovedFavorites: [String: Date] = [:]

    init(
        placeService: PlaceServiceProtocol = PlaceService(),
        favoriteService: FavoriteServiceProtocol = FavoriteService(),
        profileService: ProfileServiceProtocol = ProfileService(),
        locationManager: LocationManager = .shared
    ) {
        self.placeService = placeService
        self.favoriteService = favoriteService
        self.profileService = profileService
        self.locationManager = locationManager
    }

    // MARK: - 주변 장소

    /// 기준 좌표를 정하고 주변 장소와 찜 목록을 불러온다. 찜 ID 목록을 반환한다.
    func loadHome(isGuest: Bool) async -> Set<String>? {
        isLoadingPlaces = true
        defer { isLoadingPlaces = false }

        await resolveCoordinate(isGuest: isGuest)

        do {
            let response = try await placeService.fetchNearbyPlaces(
                latitude: coordinate.latitude,
                longitude: coordinate.longitude,
                radiusMeters: nil
            )
            places = response.places.map { Place(dto: $0) }
        } catch {
            places = []
            alertMessage = "장소 정보를 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }

        guard !isGuest else { return nil }
        return await loadFavorites()
    }

    /// 학생이 학교를 설정했다면 학교 위치, 아니면 현재 위치를 기준으로 삼는다.
    private func resolveCoordinate(isGuest: Bool) async {
        if !isGuest, let profile = try? await profileService.fetchProfile(),
           let schoolName = profile.schoolName,
           let latitude = profile.schoolLatitude,
           let longitude = profile.schoolLongitude {
            coordinate = Coordinate(latitude: latitude, longitude: longitude)
            locationTitle = "\(schoolName) 앞에서 찾는 중"
            return
        }
        coordinate = await locationManager.currentCoordinate()
        locationTitle = locationManager.isAuthorized ? "현재 위치에서 찾는 중" : "기본 위치에서 찾는 중"
    }

    // MARK: - 찜

    @discardableResult
    func loadFavorites() async -> Set<String>? {
        do {
            let favorites = try await favoriteService.fetchFavorites(
                latitude: coordinate.latitude,
                longitude: coordinate.longitude
            )
            favoritePlaces = favorites.map { Place(dto: $0) }
            return Set(favoritePlaces.map(\.id))
        } catch {
            alertMessage = "찜 목록을 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
            return nil
        }
    }

    /// 화면에서 바뀐 찜 ID 목록을 서버에 반영한다. 실패하면 false를 반환해 화면이 원래대로 돌린다.
    func syncFavorites(from oldIDs: Set<String>, to newIDs: Set<String>) async -> Bool {
        let added = newIDs.subtracting(oldIDs)
        let removed = oldIDs.subtracting(newIDs)
        guard !added.isEmpty || !removed.isEmpty else { return true }

        do {
            for placeId in added {
                if let removedAt = recentlyRemovedFavorites[placeId], Date().timeIntervalSince(removedAt) < 5 {
                    _ = try await favoriteService.restoreFavorite(placeId: placeId)
                } else {
                    _ = try await favoriteService.addFavorite(placeId: placeId)
                }
                recentlyRemovedFavorites[placeId] = nil
            }
            for placeId in removed {
                _ = try await favoriteService.removeFavorite(placeId: placeId)
                recentlyRemovedFavorites[placeId] = Date()
            }
            await loadFavorites()
            return true
        } catch let error as APIError {
            alertMessage = favoriteErrorMessage(error)
            return false
        } catch {
            alertMessage = APIError.unknown.userMessage
            return false
        }
    }

    private func favoriteErrorMessage(_ error: APIError) -> String {
        switch error.statusCode {
        case 401: return "로그인 후 찜할 수 있어요."
        case 409: return error.userMessage
        default: return "찜 상태를 변경하지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    /// 찜 목록 화면에 보여줄 장소. 서버 목록에 없는 장소(방금 찜한 장소 등)는 주변 장소에서 찾는다.
    func places(for ids: Set<String>) -> [Place] {
        var result = favoritePlaces.filter { ids.contains($0.id) }
        let known = Set(result.map(\.id))
        result += places.filter { ids.contains($0.id) && !known.contains($0.id) }
        return result
    }

    // MARK: - 장소 상세

    /// 상세 정보를 불러오고 로그인 회원의 찜 여부를 반환한다.
    func loadDetail(placeId: String) async -> Bool? {
        placeDetail = nil
        placeEvents = []
        do {
            let detail = try await placeService.fetchPlaceDetail(
                placeId: placeId,
                latitude: coordinate.latitude,
                longitude: coordinate.longitude
            )
            placeDetail = detail
            placeEvents = detail.events ?? []
            if placeEvents.isEmpty {
                placeEvents = (try? await placeService.fetchEvents(placeId: placeId)) ?? []
            }
            return detail.favorited
        } catch {
            alertMessage = "장소 정보를 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
            return nil
        }
    }

    func detailPlace(fallback place: Place) -> Place {
        guard let placeDetail, placeDetail.id == place.id else { return place }
        return Place(dto: placeDetail)
    }
}
