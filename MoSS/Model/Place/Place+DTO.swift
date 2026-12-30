import Foundation

/// 서버 응답을 기존 화면 모델(Place)로 바꾼다.
extension Place {
    /// 서버에서 장소 사진 URL을 주지 않는 목록 API용 기본 썸네일
    static let placeholderImageName = "PlaceStudy"

    init(dto: PlaceSummaryDTO, rating: String = "-") {
        var details = [PlaceTypeText.title(for: dto.type)]
        if dto.laptopAllowed == true { details.append(Facility.laptop.title) }
        if dto.callAllowed == true { details.append("통화 가능") }
        if let age = dto.ageRestriction.flatMap(AgeRestriction.init(rawValue:)), age != .allAges {
            details.append(age.title)
        }

        self.init(
            id: dto.id,
            name: dto.name,
            distance: Place.distanceText(dto.distanceMeters),
            price: Place.priceText(dto.hourlyPrice),
            details: details.filter { !$0.isEmpty }.joined(separator: " · "),
            imageName: Place.placeholderImageName,
            noiseLevel: NoiseLevel(serverValue: dto.noiseLevel)?.title ?? "",
            address: dto.address,
            rating: rating,
            latitude: dto.latitude,
            longitude: dto.longitude,
            hourlyPriceValue: dto.hourlyPrice,
            distanceMetersValue: dto.distanceMeters
        )
    }

    init(dto: PlaceDetailDTO) {
        self.init(
            id: dto.id,
            name: dto.name,
            distance: Place.distanceText(dto.distanceMeters),
            price: Place.priceText(dto.minimumHourlyPrice),
            details: ([PlaceTypeText.title(for: dto.type)] + dto.facilityTitles).filter { !$0.isEmpty }.joined(separator: " · "),
            imageName: Place.placeholderImageName,
            noiseLevel: NoiseLevel(serverValue: dto.noiseLevel)?.title ?? "",
            address: dto.address,
            rating: Place.ratingText(dto.averageRating),
            latitude: dto.latitude,
            longitude: dto.longitude,
            hourlyPriceValue: dto.minimumHourlyPrice,
            distanceMetersValue: dto.distanceMeters
        )
    }

    /// 내 리뷰처럼 장소 이름만 아는 경우
    init(id: String, name: String) {
        self.init(
            id: id,
            name: name,
            distance: "",
            price: "",
            details: "",
            imageName: Place.placeholderImageName,
            noiseLevel: "",
            address: "",
            rating: "-"
        )
    }

    static func distanceText(_ meters: Double?) -> String {
        guard let meters else { return "" }
        if meters < 1000 { return "\(Int(meters.rounded()))m" }
        return String(format: "%.1fkm", meters / 1000)
    }

    static func priceText(_ price: Int) -> String {
        "시간당 ₩\(price.formatted())"
    }

    static func ratingText(_ rating: Double?) -> String {
        guard let rating, rating > 0 else { return "-" }
        return String(format: "%.1f", rating)
    }
}
