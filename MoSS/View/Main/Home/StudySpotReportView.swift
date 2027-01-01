import MapKit
import PhotosUI
import SwiftUI

/// 새 스터디 스팟 제보 화면에서 입력한 값
struct StudySpotReportDraft {
    let placeName: String
    let placeType: String
    let address: String
    let reason: String
}

struct StudySpotReportView: View {
    let onBack: () -> Void
    /// 제보를 보내고 성공 여부를 돌려준다. 실패 안내는 부르는 쪽에서 한다.
    let onSubmit: (StudySpotReportDraft) async -> Bool

    @State private var placeName = ""
    @State private var placeType: String?
    @State private var address = ""
    @State private var reason = ""
    @State private var selectedPhotos: [PhotosPickerItem] = []
    /// 제보 사진을 올리는 API가 아직 없어 사진 선택을 숨긴다. API가 생기면 true로 바꾸고 업로드를 연결한다.
    private static let isPhotoUploadAvailable = false
    @State private var hasAttemptedSubmit = false
    @State private var isSubmitting = false
    @State private var isShowingSuccess = false
    @State private var addressResults: [MKMapItem] = []
    @State private var isShowingAddressResults = false
    @State private var isSearchingAddress = false
    @State private var addressSearchMessage: String?
    @FocusState private var focusedField: Field?

    private enum Field { case name, address, reason }

    // 서버 placeType(STUDY_CAFE·CAFE·LIBRARY·OTHER)에 맞춘 선택지
    private let placeTypes: [(title: String, value: String)] = [
        ("스터디카페", "STUDY_CAFE"),
        ("카페", "CAFE"),
        ("도서관", "LIBRARY"),
        ("기타", "OTHER")
    ]

    private var trimmedName: String { placeName.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedAddress: String { address.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isValid: Bool { !trimmedName.isEmpty && placeType != nil && !trimmedAddress.isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    intro
                    VStack(alignment: .leading, spacing: 14) {
                        nameField
                        typeField
                        addressField
                        reasonField
                        if Self.isPhotoUploadAvailable {
                            photoField
                        }
                    }
                    notice
                    submitButton
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 14)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.mossBackground.ignoresSafeArea())
        .confirmationDialog("주소를 선택해 주세요", isPresented: $isShowingAddressResults, titleVisibility: .visible) {
            ForEach(addressResults, id: \.self) { item in
                Button(Self.addressText(for: item)) { address = Self.addressText(for: item) }
            }
        }
        .alert("주소 검색", isPresented: Binding(
            get: { addressSearchMessage != nil },
            set: { if !$0 { addressSearchMessage = nil } }
        )) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(addressSearchMessage ?? "")
        }
        .alert("제보가 접수되었어요", isPresented: $isShowingSuccess) {
            Button("확인", action: onBack)
        } message: {
            Text("확인 후 지도에 반영되면 알려드릴게요.")
        }
    }

    private var header: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.mossTextPrimary)
                    .frame(width: 40, height: 40)
            }
            .accessibilityLabel("제보 내역으로 돌아가기")
            Spacer()
            Text("새 스터디 스팟 제보")
                .font(.system(size: 16, weight: .heavy))
                .foregroundStyle(Color.mossTextPrimary)
            Spacer()
            Color.clear.frame(width: 40, height: 40)
        }
        .padding(.horizontal, 20)
        .frame(height: 60)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("새로운 공부 장소를 알려주세요")
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(Color.mossTextPrimary)
            Text("제보해 주신 장소는 확인 후 지도에 반영돼요.")
                .font(.system(size: 13))
                .foregroundStyle(Color.mossBrandSage)
        }
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 7) {
            fieldLabel("장소 이름", isRequired: true, isMissing: trimmedName.isEmpty)
            TextField("", text: $placeName, prompt: placeholder("장소 이름을 입력해 주세요"))
                .font(.system(size: 13))
                .foregroundStyle(Color.mossTextPrimary)
                .focused($focusedField, equals: .name)
                .submitLabel(.next)
                .onSubmit { focusedField = .address }
                .inputBox()
        }
    }

    private var typeField: some View {
        VStack(alignment: .leading, spacing: 7) {
            fieldLabel("장소 유형", isRequired: true, isMissing: placeType == nil)
            Menu {
                ForEach(placeTypes, id: \.value) { option in
                    Button(option.title) { placeType = option.value }
                }
            } label: {
                HStack(spacing: 10) {
                    Text(placeTypes.first { $0.value == placeType }?.title ?? "장소 유형을 선택해 주세요")
                        .font(.system(size: 13))
                        .foregroundStyle(placeType == nil ? Color.mossBrandSage : Color.mossTextPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.mossBrandSage)
                        .frame(width: 16, height: 16)
                }
                .inputBox()
            }
            .accessibilityLabel("장소 유형 선택")
        }
    }

    private var addressField: some View {
        VStack(alignment: .leading, spacing: 7) {
            fieldLabel("주소", isRequired: true, isMissing: trimmedAddress.isEmpty)
            HStack(spacing: 10) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.mossBrandSage)
                    .frame(width: 16, height: 16)
                TextField("", text: $address, prompt: placeholder("도로명 또는 지번 주소"))
                    .font(.system(size: 13))
                    .foregroundStyle(Color.mossTextPrimary)
                    .focused($focusedField, equals: .address)
                    .submitLabel(.search)
                    .onSubmit(searchAddress)
                Button(action: searchAddress) {
                    if isSearchingAddress {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("주소 검색")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(Color.mossPrimaryGreen)
                    }
                }
                .disabled(isSearchingAddress)
            }
            .inputBox()
        }
    }

    private var reasonField: some View {
        VStack(alignment: .leading, spacing: 7) {
            fieldLabel("공부하기 좋은 이유", isRequired: false)
            ZStack(alignment: .topLeading) {
                if reason.isEmpty {
                    Text("소음, 콘센트, 좌석 등 다른 이용자에게 도움이 될 정보를 알려주세요.")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.mossBrandSage)
                        .lineSpacing(3)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $reason)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.mossTextPrimary)
                    .scrollContentBackground(.hidden)
                    .padding(.horizontal, -5)
                    .padding(.vertical, -8)
                    .focused($focusedField, equals: .reason)
                    .onChange(of: reason) { _, newValue in
                        if newValue.count > 500 { reason = String(newValue.prefix(500)) }
                    }
            }
            .frame(height: 54, alignment: .topLeading)
            .inputBox()
        }
    }

    private var photoField: some View {
        VStack(alignment: .leading, spacing: 7) {
            fieldLabel("장소 사진", isRequired: false)
            PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 3, matching: .images) {
                HStack(spacing: 10) {
                    Image("InfoReportCamera")
                        .frame(width: 18, height: 18)
                        .foregroundStyle(Color.mossPrimaryGreen)
                        .padding(8)
                        .background(Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 8))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(selectedPhotos.isEmpty ? "사진 추가" : "사진 \(selectedPhotos.count)장 선택됨")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(Color.mossTextPrimary)
                        Text("입구나 좌석을 찍은 사진 · 최대 3장")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.mossBrandSage)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.mossBrandSage)
                        .frame(width: 17, height: 17)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.mossLine, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    private var notice: some View {
        HStack(spacing: 9) {
            Image("InfoReportInfo")
                .frame(width: 16, height: 16)
                .foregroundStyle(Color.mossPrimaryGreen)
            Text("이미 등록된 장소의 정보가 틀렸다면 장소 상세에서 ‘정보 오류 제보’를 이용해 주세요.")
                .font(.system(size: 12))
                .foregroundStyle(Color.mossPrimaryGreen)
                .lineSpacing(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 12))
    }

    private var submitButton: some View {
        Button(action: submit) {
            HStack(spacing: 8) {
                if isSubmitting {
                    ProgressView().tint(.white)
                }
                Text(isSubmitting ? "제보하는 중..." : "제보하기")
            }
            .font(.system(size: 14, weight: .heavy))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Color.mossDarkAction, in: RoundedRectangle(cornerRadius: 12))
        }
        .disabled(isSubmitting)
        .opacity(isValid ? 1 : 0.7)
    }

    // MARK: - 구성 요소

    private func fieldLabel(_ title: String, isRequired: Bool, isMissing: Bool = false) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.mossTextPrimary)
            Text(isRequired ? "필수" : "선택")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(isRequired ? Color.mossPrimaryGreen : Color.mossBrandSage)
            if isRequired && hasAttemptedSubmit && isMissing {
                Text("입력해 주세요")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.mossError)
            }
        }
    }

    private func placeholder(_ text: String) -> Text {
        Text(text).foregroundStyle(Color.mossBrandSage)
    }

    // MARK: - 동작

    /// 입력한 주소(없으면 장소 이름)로 지도 검색을 해 정확한 주소를 고르게 한다
    private func searchAddress() {
        let query = trimmedAddress.isEmpty ? trimmedName : trimmedAddress
        guard !query.isEmpty else {
            addressSearchMessage = "장소 이름이나 주소를 먼저 입력해 주세요."
            return
        }
        focusedField = nil
        isSearchingAddress = true
        Task {
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = query
            let items = (try? await MKLocalSearch(request: request).start().mapItems) ?? []
            isSearchingAddress = false
            addressResults = Array(items.prefix(5))
            if addressResults.isEmpty {
                addressSearchMessage = "검색 결과가 없어요. 주소를 직접 입력해 주세요."
            } else {
                isShowingAddressResults = true
            }
        }
    }

    private static func addressText(for item: MKMapItem) -> String {
        let mark = item.placemark
        let parts = [mark.administrativeArea, mark.locality, mark.subLocality, mark.thoroughfare, mark.subThoroughfare]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
        let text = parts.joined(separator: " ")
        return text.isEmpty ? (item.name ?? "") : text
    }

    private func submit() {
        hasAttemptedSubmit = true
        guard isValid, let placeType else {
            if trimmedName.isEmpty {
                focusedField = .name
            } else if trimmedAddress.isEmpty {
                focusedField = .address
            }
            return
        }
        focusedField = nil
        isSubmitting = true
        let draft = StudySpotReportDraft(
            placeName: trimmedName,
            placeType: placeType,
            address: trimmedAddress,
            reason: reason.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        Task {
            let succeeded = await onSubmit(draft)
            isSubmitting = false
            if succeeded { isShowingSuccess = true }
        }
    }
}

private extension View {
    /// 제보 화면 입력칸 공통 모양 (흰 배경, 얇은 테두리, 12pt 둥근 모서리)
    func inputBox() -> some View {
        padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.mossLine, lineWidth: 1))
    }
}

#Preview {
    StudySpotReportView(onBack: {}, onSubmit: { _ in true })
}
