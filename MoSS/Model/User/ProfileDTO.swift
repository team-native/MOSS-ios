import Foundation

/// GET /auth/profile, PUT·DELETE /auth/profile/school 응답 data
struct ProfileResponse: Decodable, Equatable {
    let name: String
    let email: String
    let number: String
    let grade: Grade?
    let role: UserRole?
    let reviewCount: Int?
    let reportCount: Int?
    let schoolName: String?
    let schoolLatitude: Double?
    let schoolLongitude: Double?
}

/// PATCH /auth/profile 요청. 바꿀 항목만 채운다. (nil은 전송하지 않음)
struct ProfileUpdateRequest: Encodable {
    var name: String?
    var number: String?
    var grade: Grade?
    var password: String?

    var isEmpty: Bool {
        name == nil && number == nil && grade == nil && password == nil
    }
}

/// PUT /auth/profile/school 요청
struct SchoolRequest: Encodable {
    let schoolName: String
    let latitude: Double
    let longitude: Double
}
