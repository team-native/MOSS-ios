import Foundation

/// POST·DELETE /favorites/{placeId}, POST /favorites/{placeId}/restore 응답 data
struct FavoriteStatusResponse: Decodable {
    @FlexibleID var placeId: String
    let favorited: Bool
    let activeFavoriteCount: Int
    /// 찜 해제 후 되돌릴 수 있는 마감 시각 (5초)
    let undoExpiresAt: String?
}
