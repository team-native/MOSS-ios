import CoreLocation
import Foundation

/// 매장 기본 정보·운영 정보·정책·메뉴·공개 여부·대시보드
extension MerchantViewModel {
    func loadStore() async {
        guard let placeId else { return }
        do {
            place = try await businessService.fetchPlace(placeId: placeId)
        } catch {
            alertMessage = "매장 정보를 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
        dashboard = try? await businessService.fetchDashboard(placeId: placeId)
        await loadProducts()
    }

    // MARK: - 매장 정보 수정

    func saveStoreInfo(_ draft: MerchantStoreInfoDraft) async -> Bool {
        let addressChanged = draft.address.trimmingCharacters(in: .whitespacesAndNewlines) != place?.address
        let isSaved = await updatePlace { request in
            draft.apply(to: &request)
            // 주소가 바뀌면 지도 위치도 바꾼다. 좌표를 찾지 못하면 기존 위치를 유지한다.
            if addressChanged, let coordinate = await Self.coordinate(for: request.address) {
                request.latitude = coordinate.latitude
                request.longitude = coordinate.longitude
            }
        }
        guard isSaved else { return false }

        if let photoData = draft.photoData, let placeId {
            do {
                _ = try await businessService.setRepresentativePhoto(placeId: placeId, fileName: "store.jpg", data: photoData)
            } catch {
                alertMessage = "매장 정보는 저장했지만 대표 사진을 올리지 못했어요.\n잠시 후 다시 시도해주세요."
                return false
            }
        }
        return true
    }

    func saveOperationInfo(_ draft: MerchantOperationInfoDraft) async -> Bool {
        await updatePlace { draft.apply(to: &$0) }
    }

    func savePolicy(_ draft: MerchantStorePolicyDraft) async -> Bool {
        await updatePlace { draft.apply(to: &$0) }
    }

    /// 최신 매장 정보에서 시작해 화면이 바꾼 항목만 고쳐 저장한다.
    private func updatePlace(_ change: (inout BusinessPlaceUpdateRequest) async -> Void) async -> Bool {
        guard let placeId = requirePlaceId() else { return false }
        guard let place else {
            alertMessage = "매장 정보를 아직 불러오지 못했어요.\n잠시 후 다시 시도해주세요."
            return false
        }
        var request = place.makeUpdateRequest()
        await change(&request)
        do {
            self.place = try await businessService.updatePlace(placeId: placeId, request)
            return true
        } catch let error as APIError {
            alertMessage = error.statusCode == 400 ? error.userMessage : "매장 정보를 저장하지 못했습니다.\n잠시 후 다시 시도해주세요."
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return false
    }

    private static func coordinate(for address: String) async -> CLLocationCoordinate2D? {
        let placemarks = try? await CLGeocoder().geocodeAddressString(address)
        return placemarks?.first?.location?.coordinate
    }

    // MARK: - 공개 여부

    func setPublic(_ isPublic: Bool) async -> Bool {
        guard let placeId = requirePlaceId() else { return false }
        do {
            let isNowPublic = try await businessService.updateVisibility(placeId: placeId, isPublic: isPublic)
            dashboard = try? await businessService.fetchDashboard(placeId: placeId)
            return isNowPublic == isPublic
        } catch {
            alertMessage = "공개 상태를 바꾸지 못했습니다.\n잠시 후 다시 시도해주세요."
            return false
        }
    }

    // MARK: - 메뉴

    func loadProducts() async {
        guard let placeId else { return }
        do {
            let items = try await businessService.fetchProducts(placeId: placeId)
            products = items.sorted { $0.sortOrder < $1.sortOrder }.map(MerchantMenuItem.init(dto:))
        } catch {
            alertMessage = "메뉴를 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    /// 새 메뉴는 등록하고 기존 메뉴는 수정한다. 저장된 메뉴를 반환한다.
    func saveProduct(_ item: MerchantMenuItem) async -> MerchantMenuItem? {
        guard let placeId = requirePlaceId() else { return nil }
        let current = products ?? []
        let isNew = !current.contains { $0.id == item.id }
        let sortOrder = current.firstIndex { $0.id == item.id } ?? current.count
        do {
            let saved: ProductDTO
            if isNew {
                saved = try await businessService.createProduct(placeId: placeId, item.makeRequest(sortOrder: sortOrder))
            } else {
                saved = try await businessService.updateProduct(placeId: placeId, productId: item.id, item.makeRequest(sortOrder: sortOrder))
            }
            await loadProducts()
            return MerchantMenuItem(dto: saved)
        } catch let error as APIError {
            alertMessage = error.statusCode == 400 ? error.userMessage : "메뉴를 저장하지 못했습니다.\n잠시 후 다시 시도해주세요."
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return nil
    }

    func deleteProduct(_ item: MerchantMenuItem) async -> Bool {
        guard let placeId = requirePlaceId() else { return false }
        do {
            try await businessService.deleteProduct(placeId: placeId, productId: item.id)
            await loadProducts()
            return true
        } catch let error as APIError {
            alertMessage = error.statusCode == 404 ? "이미 삭제된 메뉴예요." : "메뉴를 삭제하지 못했습니다.\n잠시 후 다시 시도해주세요."
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return false
    }
}
