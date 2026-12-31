import PhotosUI
import SwiftUI
import UIKit

struct ProfileEditView: View {
    let onBack: () -> Void

    @StateObject private var viewModel = MyPageViewModel()
    @State private var nickname = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var profileImage: UIImage?
    @State private var isShowingSaveNotice = false

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    profileSection
                    photoSection
                    formSection
                    saveButton
                        .padding(.top, 4)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .background(Color.mossBackground.ignoresSafeArea())
        .onChange(of: selectedPhoto) { _, newPhoto in
            guard let newPhoto else { return }
            Task {
                guard let data = try? await newPhoto.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else { return }
                profileImage = image
            }
        }
        .alert("저장 완료", isPresented: $isShowingSaveNotice) {
            Button("확인", action: onBack)
        } message: {
            // 프로필 사진 업로드 API가 없어 사진은 이 기기에서만 보인다
            Text("회원 정보가 저장되었어요.")
        }
        .alert("안내", isPresented: Binding(
            get: { viewModel.alertMessage != nil },
            set: { if !$0 { viewModel.alertMessage = nil } }
        )) {
            Button("확인", role: .cancel) { }
        } message: {
            Text(viewModel.alertMessage ?? "")
        }
        .task {
            await viewModel.loadProfile()
            if nickname.isEmpty, let name = viewModel.profile?.name {
                nickname = name
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.mossTextPrimary)
                    .frame(width: 36, height: 36)
                    .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 18))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(Color.mossSageTint, lineWidth: 1)
                    }
            }
            .accessibilityLabel("마이페이지로 돌아가기")
            Text("회원 정보 수정")
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(Color.mossTextPrimary)
                .frame(maxWidth: .infinity)
            Color.clear.frame(width: 36, height: 36)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    private var profileSection: some View {
        VStack(spacing: 12) {
            Text("프로필")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.mossBrandSage)
            Group {
                if let profileImage {
                    Image(uiImage: profileImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    defaultAvatar
                }
            }
            .frame(width: 108, height: 108)
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.1), radius: 5, y: 5)
            .accessibilityLabel("프로필 이미지")
        }
        .frame(maxWidth: .infinity)
    }

    /// 프로필 사진이 없을 때 보여주는 기본 이미지
    private var defaultAvatar: some View {
        ZStack {
            Color.mossBrandSage
            VStack(spacing: 6) {
                Circle()
                    .fill(Color.mossSageTint)
                    .frame(width: 36, height: 36)
                Capsule()
                    .fill(Color.mossSageTint)
                    .frame(width: 78, height: 44)
            }
            .offset(y: 16)
        }
    }

    private var photoSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("프로필 사진 바꾸기")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.mossBrandSage)
            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                HStack(spacing: 0) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 15, weight: .semibold))
                    Text("프로필 사진 바꾸기")
                        .frame(maxWidth: .infinity)
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.mossPrimaryGreen)
                .padding(.horizontal, 18)
                .frame(width: 264, height: 44)
                .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 22))
                .overlay {
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(Color.mossSageTint, lineWidth: 1)
                }
            }
        }
    }

    private var formSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("기본 정보")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.mossBrandSage)
            labeledField("닉네임") {
                TextField("닉네임", text: $nickname)
                    .textInputAutocapitalization(.never)
            }
            labeledField("이메일") {
                TextField("이메일", text: .constant(viewModel.profile?.email ?? ""))
                    .disabled(true)
            }
            labeledField("전화번호") {
                TextField("전화번호", text: .constant(viewModel.profile?.number ?? ""))
                    .disabled(true)
            }
        }
    }

    private func labeledField<Field: View>(_ title: String, @ViewBuilder content: () -> Field) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.mossBrandSage)
            content()
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color.mossTextPrimary)
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 16))
                .overlay {
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.mossSageTint, lineWidth: 1)
                }
        }
    }

    private var saveButton: some View {
        Button {
            Task {
                guard await viewModel.updateProfile(name: nickname, password: "") else { return }
                isShowingSaveNotice = true
            }
        } label: {
            Text(viewModel.isSaving ? "저장 중..." : "저장")
                .font(.system(size: 16, weight: .heavy))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(Color.mossDarkAction, in: RoundedRectangle(cornerRadius: 18))
        }
        .disabled(viewModel.isSaving)
    }
}
