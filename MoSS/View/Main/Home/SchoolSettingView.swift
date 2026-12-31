import MapKit
import SwiftUI

/// 학교 검색 결과 한 줄
struct SchoolSearchResult: Identifiable, Equatable {
    let id: String
    let name: String
    let region: String
    let latitude: Double
    let longitude: Double
}

struct SchoolSettingView: View {
    let onBack: () -> Void

    @StateObject private var viewModel = MyPageViewModel()
    @State private var query = ""
    @State private var results: [SchoolSearchResult] = []
    @State private var isSearching = false
    @State private var isShowingClearConfirmation = false

    private var registeredSchoolName: String? {
        guard let name = viewModel.profile?.schoolName, !name.isEmpty else { return nil }
        return name
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    intro
                    registeredSection
                    searchSection
                    notice
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 14)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.mossBackground.ignoresSafeArea())
        .task { await viewModel.loadProfile() }
        .task(id: query) { await search() }
        .confirmationDialog("등록한 학교를 해제할까요?", isPresented: $isShowingClearConfirmation, titleVisibility: .visible) {
            Button("등록 해제", role: .destructive) {
                Task { await viewModel.clearSchool() }
            }
        } message: {
            Text("학교와의 거리가 표시되지 않아요.")
        }
        .alert("알림", isPresented: Binding(
            get: { viewModel.alertMessage != nil },
            set: { if !$0 { viewModel.alertMessage = nil } }
        )) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(viewModel.alertMessage ?? "")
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
            .accessibilityLabel("마이페이지로 돌아가기")
            Spacer()
            Text("학교 설정")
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
            Text("내 학교를 설정해 주세요")
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(Color.mossTextPrimary)
            Text("등록한 학교를 기준으로 장소까지의 거리를 계산해요.")
                .font(.system(size: 13))
                .foregroundStyle(Color.mossBrandSage)
        }
    }

    private var registeredSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionLabel("등록된 학교")
            HStack(spacing: 12) {
                Image(systemName: "building.columns")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.mossPrimaryGreen)
                    .frame(width: 40, height: 40)
                    .background(Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 4) {
                    Text(registeredSchoolName ?? "등록한 학교가 없어요")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(registeredSchoolName == nil ? Color.mossBrandSage : Color.mossTextPrimary)
                    Text(registeredSchoolName == nil ? "아래에서 학교를 검색해 등록해 주세요" : "학교와의 거리 기준")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.mossBrandSage)
                }
                Spacer(minLength: 0)
                if registeredSchoolName != nil {
                    Button { isShowingClearConfirmation = true } label: {
                        Text("등록 해제")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.mossError)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.mossLine, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isSaving)
                }
            }
            .padding(15)
            .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.mossLine, lineWidth: 1))
        }
    }

    private var searchSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionLabel("학교 검색")
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.mossBrandSage)
                    .frame(width: 17, height: 17)
                TextField("", text: $query, prompt: Text("학교 이름을 입력해 주세요").foregroundStyle(Color.mossBrandSage))
                    .font(.system(size: 14))
                    .foregroundStyle(Color.mossTextPrimary)
                    .submitLabel(.search)
                if isSearching {
                    ProgressView().controlSize(.small)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.mossLine, lineWidth: 1))

            if !results.isEmpty {
                VStack(spacing: 0) {
                    ForEach(results) { school in
                        resultRow(school)
                        if school.id != results.last?.id {
                            Rectangle().fill(Color.mossLine).frame(height: 1)
                        }
                    }
                }
                .padding(.horizontal, 15)
                .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.mossLine, lineWidth: 1))
            } else if !query.trimmingCharacters(in: .whitespaces).isEmpty && !isSearching {
                Text("검색 결과가 없어요. 학교 이름을 다시 확인해 주세요.")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.mossBrandSage)
                    .padding(.horizontal, 4)
            }
        }
    }

    private func resultRow(_ school: SchoolSearchResult) -> some View {
        let isRegistered = school.name == registeredSchoolName
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(school.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.mossTextPrimary)
                Text(school.region)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.mossBrandSage)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if isRegistered {
                Text("등록됨")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.mossPrimaryGreen)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.mossSageTint, in: Capsule())
            } else {
                Button {
                    Task { await viewModel.setSchool(school) }
                } label: {
                    Text("등록")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.mossDarkAction, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isSaving)
            }
        }
        .padding(.vertical, 12)
    }

    private var notice: some View {
        HStack(spacing: 9) {
            Image("InfoReportInfo")
                .frame(width: 16, height: 16)
                .foregroundStyle(Color.mossPrimaryGreen)
            Text("학교는 한 곳만 등록할 수 있어요. 다른 학교를 등록하면 거리 기준도 바뀌어요.")
                .font(.system(size: 12))
                .foregroundStyle(Color.mossPrimaryGreen)
                .lineSpacing(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 12))
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .heavy))
            .foregroundStyle(Color.mossTextPrimary)
    }

    // MARK: - 검색

    /// 학교 검색 API가 없어 지도 검색(학교·대학 장소만)으로 찾는다. 입력이 멈추면 검색한다.
    private func search() async {
        let keyword = query.trimmingCharacters(in: .whitespaces)
        guard !keyword.isEmpty else {
            results = []
            return
        }
        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled else { return }
        isSearching = true
        defer { isSearching = false }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = keyword
        request.resultTypes = .pointOfInterest
        request.pointOfInterestFilter = MKPointOfInterestFilter(including: [.school, .university])
        let items = (try? await MKLocalSearch(request: request).start().mapItems) ?? []
        guard !Task.isCancelled else { return }
        results = items.prefix(10).compactMap(Self.makeResult)
    }

    private static func makeResult(_ item: MKMapItem) -> SchoolSearchResult? {
        guard let name = item.name, !name.isEmpty else { return nil }
        let mark = item.placemark
        let coordinate = mark.coordinate
        return SchoolSearchResult(
            id: "\(name)-\(coordinate.latitude)-\(coordinate.longitude)",
            name: name,
            region: regionText(area: mark.administrativeArea, district: mark.locality ?? mark.subLocality),
            latitude: coordinate.latitude,
            longitude: coordinate.longitude
        )
    }

    /// "광주광역시 북구" → "광주 북구"
    private static func regionText(area: String?, district: String?) -> String {
        var shortArea = area ?? ""
        for suffix in ["특별자치시", "특별자치도", "광역시", "특별시"] where shortArea.hasSuffix(suffix) {
            shortArea = String(shortArea.dropLast(suffix.count))
        }
        return [shortArea, district ?? ""].filter { !$0.isEmpty }.joined(separator: " ")
    }
}

#Preview {
    SchoolSettingView(onBack: {})
}
