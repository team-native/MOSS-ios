import Foundation

protocol ProfileServiceProtocol {
    func fetchProfile() async throws -> ProfileResponse
    func updateProfile(_ request: ProfileUpdateRequest) async throws -> ProfileResponse
    func setSchool(_ request: SchoolRequest) async throws -> ProfileResponse
    func clearSchool() async throws -> ProfileResponse
    func deleteAccount() async throws
}

final class ProfileService: ProfileServiceProtocol {
    private let network: NetworkServiceProtocol

    init(network: NetworkServiceProtocol = NetworkService.shared) {
        self.network = network
    }

    func fetchProfile() async throws -> ProfileResponse {
        try await network.requestData(ProfileAPI.profile)
    }

    func updateProfile(_ request: ProfileUpdateRequest) async throws -> ProfileResponse {
        try await network.requestData(ProfileAPI.update(request))
    }

    func setSchool(_ request: SchoolRequest) async throws -> ProfileResponse {
        try await network.requestData(ProfileAPI.setSchool(request))
    }

    func clearSchool() async throws -> ProfileResponse {
        try await network.requestData(ProfileAPI.clearSchool)
    }

    func deleteAccount() async throws {
        try await network.requestVoid(ProfileAPI.deleteAccount)
    }
}
