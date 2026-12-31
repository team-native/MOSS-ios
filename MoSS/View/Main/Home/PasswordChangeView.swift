import SwiftUI

/// 마이페이지 › 비밀번호 변경
struct PasswordChangeView: View {
    let onBack: () -> Void

    @StateObject private var viewModel = MyPageViewModel()
    @State private var password = ""
    @State private var passwordConfirm = ""
    @State private var hasAttemptedSave = false
    @State private var isShowingSaveNotice = false
    @FocusState private var focusedField: Field?

    private enum Field: Hashable { case password, confirm }

    private var passwordError: String? {
        guard hasAttemptedSave || !password.isEmpty else { return nil }
        return Validator.isValidPassword(password) ? nil : "영문, 숫자, 특수문자를 포함해 6자~15자 입력해 주세요."
    }

    private var confirmError: String? {
        guard !passwordConfirm.isEmpty || hasAttemptedSave else { return nil }
        return password == passwordConfirm ? nil : "비밀번호가 일치하지 않아요."
    }

    private var confirmSuccess: String? {
        guard !passwordConfirm.isEmpty, password == passwordConfirm else { return nil }
        return "비밀번호가 일치해요."
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    MoSSTextField(
                        label: "새 비밀번호",
                        placeholder: "새 비밀번호를 입력해 주세요",
                        text: $password,
                        isSecure: true,
                        errorMessage: passwordError,
                        textContentType: .newPassword,
                        helperMessage: "영문, 숫자, 특수문자를 포함해 6자~15자 입력해 주세요."
                    )
                    .focused($focusedField, equals: .password)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .confirm }

                    MoSSTextField(
                        label: "새 비밀번호 확인",
                        placeholder: "비밀번호를 한번 더 입력하세요",
                        text: $passwordConfirm,
                        isSecure: true,
                        errorMessage: confirmError,
                        textContentType: .newPassword,
                        successMessage: confirmSuccess
                    )
                    .focused($focusedField, equals: .confirm)

                    saveButton
                        .padding(.top, 12)
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.mossBackground.ignoresSafeArea())
        .alert("변경 완료", isPresented: $isShowingSaveNotice) {
            Button("확인", action: onBack)
        } message: {
            Text("비밀번호가 변경되었어요.")
        }
        .alert("안내", isPresented: Binding(
            get: { viewModel.alertMessage != nil },
            set: { if !$0 { viewModel.alertMessage = nil } }
        )) {
            Button("확인", role: .cancel) { }
        } message: {
            Text(viewModel.alertMessage ?? "")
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
            Text("비밀번호 변경")
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(Color.mossTextPrimary)
                .frame(maxWidth: .infinity)
            Color.clear.frame(width: 36, height: 36)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    private var saveButton: some View {
        Button(action: save) {
            Text(viewModel.isSaving ? "변경 중..." : "비밀번호 변경하기")
                .font(.system(size: 16, weight: .heavy))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(Color.mossDarkAction, in: RoundedRectangle(cornerRadius: 18))
        }
        .disabled(viewModel.isSaving)
    }

    private func save() {
        focusedField = nil
        hasAttemptedSave = true
        guard passwordError == nil, confirmError == nil, !password.isEmpty else { return }
        Task {
            // 닉네임은 비워 보내 비밀번호만 바꾼다
            guard await viewModel.updateProfile(name: "", password: password) else { return }
            password = ""
            passwordConfirm = ""
            hasAttemptedSave = false
            isShowingSaveNotice = true
        }
    }
}
