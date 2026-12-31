import Foundation

/// 마이페이지·회원 정보 수정·회원 탈퇴를 담당한다.
@MainActor
final class MyPageViewModel: ObservableObject {
    @Published private(set) var profile: ProfileResponse?
    @Published private(set) var isSaving = false
    @Published var alertMessage: String?

    private let profileService: ProfileServiceProtocol

    init(profileService: ProfileServiceProtocol = ProfileService()) {
        self.profileService = profileService
    }

    /// 프로필의 회원 유형(role)으로 구분하고, 값이 없으면 학년이 없는 계정을 업주로 본다.
    var isBusiness: Bool {
        guard let profile else { return false }
        if let role = profile.role { return role == .business }
        return profile.grade == nil
    }

    func loadProfile() async {
        do {
            profile = try await profileService.fetchProfile()
        } catch {
            alertMessage = "회원 정보를 불러오지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    /// 바뀐 항목만 서버에 보낸다. 성공하면 true
    func updateProfile(name: String, password: String) async -> Bool {
        var request = ProfileUpdateRequest()
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty, trimmedName != profile?.name {
            guard trimmedName.count <= 100 else {
                alertMessage = "닉네임은 100자 이하로 입력해주세요."
                return false
            }
            request.name = trimmedName
        }
        if !password.isEmpty {
            guard Validator.isValidPassword(password) else {
                alertMessage = "비밀번호는 6~15자이며 영문·숫자·특수문자를 모두 포함해야 합니다."
                return false
            }
            request.password = password
        }
        guard !request.isEmpty else {
            alertMessage = "변경할 내용을 입력해주세요."
            return false
        }

        isSaving = true
        defer { isSaving = false }

        do {
            _ = try await profileService.updateProfile(request)
            await loadProfile()
            return true
        } catch let error as APIError {
            alertMessage = [400, 409].contains(error.statusCode ?? 0) ? error.userMessage : "회원 정보를 저장하지 못했습니다.\n잠시 후 다시 시도해주세요."
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
        return false
    }

    // MARK: - 학교 설정

    func setSchool(_ school: SchoolSearchResult) async {
        isSaving = true
        defer { isSaving = false }
        do {
            profile = try await profileService.setSchool(
                SchoolRequest(schoolName: school.name, latitude: school.latitude, longitude: school.longitude)
            )
        } catch let error as APIError {
            alertMessage = error.statusCode == 400 ? error.userMessage : "학교를 등록하지 못했습니다.\n잠시 후 다시 시도해주세요."
        } catch {
            alertMessage = APIError.unknown.userMessage
        }
    }

    func clearSchool() async {
        isSaving = true
        defer { isSaving = false }
        do {
            profile = try await profileService.clearSchool()
        } catch {
            alertMessage = "학교 등록을 해제하지 못했습니다.\n잠시 후 다시 시도해주세요."
        }
    }

    func deleteAccount() async -> Bool {
        do {
            try await profileService.deleteAccount()
            return true
        } catch {
            alertMessage = "탈퇴 요청을 처리하지 못했습니다.\n잠시 후 다시 시도해주세요."
            return false
        }
    }
}
