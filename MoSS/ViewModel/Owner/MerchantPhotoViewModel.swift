import Foundation

/// 매장 사진 관리 화면. 사진 목록을 불러오고 추가·삭제한다.
@MainActor
final class MerchantPhotoViewModel: ObservableObject {
    @Published private(set) var photos: [PlacePhotoDTO] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isSaving = false
    @Published var alertMessage: String?

    /// 서버 제한: 대표 사진 1장 + 추가 사진 최대 10장, 한 장 10MB
    static let maxAdditionalPhotos = 10
    static let maxPhotoBytes = 10 * 1024 * 1024

    private let placeId: String?
    private let businessService: BusinessServiceProtocol

    init(placeId: String?, businessService: BusinessServiceProtocol = BusinessService()) {
        self.placeId = placeId
        self.businessService = businessService
    }

    /// 대표 사진을 맨 앞에 두고, 나머지는 서버 순서(sortOrder)대로 보여준다
    var sortedPhotos: [PlacePhotoDTO] {
        photos.sorted { lhs, rhs in
            if lhs.representative != rhs.representative { return lhs.representative }
            return (lhs.sortOrder ?? .max) < (rhs.sortOrder ?? .max)
        }
    }

    /// 더 올릴 수 있는 추가 사진 수
    var remainingSlots: Int {
        max(Self.maxAdditionalPhotos - photos.filter { !$0.representative }.count, 0)
    }

    func load() async {
        guard let placeId = requirePlaceId() else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let response = try await businessService.fetchPhotos(placeId: placeId)
            var loaded = response.photos
            // 대표 사진이 목록에 없이 따로 오면 앞에 붙인다
            if let representative = response.representativePhoto, !loaded.contains(where: { $0.id == representative.id }) {
                loaded.insert(representative, at: 0)
            }
            photos = loaded
        } catch {
            alertMessage = "사진을 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    /// 고른 사진을 차례로 올린다. 일부만 실패하면 올린 사진은 남기고 실패한 장수를 알려준다.
    func addPhotos(_ images: [Data]) async {
        guard let placeId = requirePlaceId(), !images.isEmpty else { return }
        let sizedImages = images.filter { $0.count <= Self.maxPhotoBytes }
        let oversizedCount = images.count - sizedImages.count
        let accepted = Array(sizedImages.prefix(remainingSlots))
        let overLimitCount = sizedImages.count - accepted.count
        var notices: [String] = []
        if oversizedCount > 0 { notices.append("10MB가 넘는 사진 \(oversizedCount)장은 제외했어요.") }
        if overLimitCount > 0 { notices.append("추가 사진은 최대 \(Self.maxAdditionalPhotos)장이라 \(overLimitCount)장은 제외했어요.") }
        defer {
            if !notices.isEmpty {
                alertMessage = ([alertMessage].compactMap { $0 } + notices).joined(separator: "\n")
            }
        }
        guard !accepted.isEmpty else { return }
        isSaving = true
        defer { isSaving = false }
        var failedCount = 0
        for (index, data) in accepted.enumerated() {
            do {
                let photo = try await businessService.addPhoto(placeId: placeId, fileName: "store-photo-\(index + 1).jpg", data: data)
                photos.append(photo)
            } catch {
                failedCount += 1
            }
        }
        if failedCount > 0 {
            alertMessage = "사진 \(failedCount)장을 올리지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    /// 선택한 사진을 지운다. 지우지 못한 사진은 선택에 남도록 그 ID를 돌려준다.
    func deletePhotos(ids: Set<String>) async -> Set<String> {
        guard let placeId = requirePlaceId() else { return ids }
        isSaving = true
        defer { isSaving = false }
        var failedIDs: Set<String> = []
        for id in ids {
            do {
                try await businessService.deletePhoto(placeId: placeId, photoId: id)
                photos.removeAll { $0.id == id }
            } catch {
                failedIDs.insert(id)
            }
        }
        if !failedIDs.isEmpty {
            alertMessage = "사진 \(failedIDs.count)장을 삭제하지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
        return failedIDs
    }

    private func requirePlaceId() -> String? {
        guard let placeId else {
            alertMessage = "연결된 매장 정보를 찾지 못했어요.\n사업자 인증이 승인된 뒤 다시 시도해주세요."
            return nil
        }
        return placeId
    }
}
