import PhotosUI
import SwiftUI
import UIKit

struct MerchantPhotoManagementView: View {
    let storeName: String?
    let onBack: () -> Void

    @StateObject private var viewModel: MerchantPhotoViewModel
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var selectedIDs: Set<String> = []
    @State private var isShowingDeleteConfirmation = false

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    init(placeId: String?, storeName: String?, onBack: @escaping () -> Void) {
        self.storeName = storeName
        self.onBack = onBack
        _viewModel = StateObject(wrappedValue: MerchantPhotoViewModel(placeId: placeId))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    intro
                    galleryToolbar
                    if viewModel.photos.isEmpty {
                        if !viewModel.isLoading { emptyState }
                    } else {
                        photoGrid
                    }
                    if !selectedIDs.isEmpty {
                        selectionBar
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    notice
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 14)
            }
            .refreshable { await viewModel.load() }
        }
        .background(Color.mossBackground.ignoresSafeArea())
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: selectedIDs)
        .task { await viewModel.load() }
        .onChange(of: pickerItems) { _, items in
            guard !items.isEmpty else { return }
            Task {
                await viewModel.addPhotos(await loadImages(items))
                pickerItems = []
            }
        }
        .confirmationDialog("선택한 사진 \(selectedIDs.count)장을 삭제할까요?", isPresented: $isShowingDeleteConfirmation, titleVisibility: .visible) {
            Button("삭제", role: .destructive) {
                Task { selectedIDs = await viewModel.deletePhotos(ids: selectedIDs) }
            }
        } message: {
            Text("삭제한 사진은 되돌릴 수 없어요.")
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
            .accessibilityLabel("매장 관리로 돌아가기")
            Spacer()
            Text("매장 사진 관리")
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
            Text(storeName ?? "내 매장")
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(Color.mossTextPrimary)
            Text("매장에 노출되는 사진을 추가하거나 삭제할 수 있어요.")
                .font(.system(size: 13))
                .foregroundStyle(Color.mossBrandSage)
        }
    }

    private var galleryToolbar: some View {
        HStack {
            Text("등록된 사진 \(viewModel.photos.count)장")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Color.mossTextPrimary)
            Spacer()
            if viewModel.remainingSlots == 0 {
                // 가득 차면 고르기 전에 알려준다
                Button {
                    viewModel.alertMessage = "추가 사진은 최대 \(MerchantPhotoViewModel.maxAdditionalPhotos)장까지 등록할 수 있어요.\n사진을 삭제한 뒤 다시 추가해주세요."
                } label: {
                    addPhotoLabel
                }
                .buttonStyle(.plain)
            } else {
                PhotosPicker(selection: $pickerItems, maxSelectionCount: viewModel.remainingSlots, matching: .images) {
                    addPhotoLabel
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isSaving)
            }
        }
    }

    private var addPhotoLabel: some View {
        HStack(spacing: 6) {
            if viewModel.isSaving {
                ProgressView().controlSize(.small).tint(.white)
            } else {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .bold))
                    .frame(width: 16, height: 16)
            }
            Text("사진 추가")
                .font(.system(size: 14, weight: .bold))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .background(Color.mossDarkAction, in: RoundedRectangle(cornerRadius: 10))
    }

    private var photoGrid: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(viewModel.sortedPhotos) { photo in
                photoCell(photo)
            }
        }
    }

    private func photoCell(_ photo: PlacePhotoDTO) -> some View {
        let isSelected = selectedIDs.contains(photo.id)
        return Button {
            // 대표 사진은 기본 정보 수정에서만 바꿀 수 있어 선택하지 않는다
            guard !photo.representative else { return }
            if isSelected {
                selectedIDs.remove(photo.id)
            } else {
                selectedIDs.insert(photo.id)
            }
        } label: {
            AsyncImage(url: photo.resolvedURL) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    Color.mossSageSoft
                        .overlay {
                            Image(systemName: phase.error == nil ? "photo" : "exclamationmark.triangle")
                                .foregroundStyle(Color.mossTextMuted)
                        }
                }
            }
            .frame(height: 102)
            .frame(maxWidth: .infinity)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.mossPrimaryGreen : .clear, lineWidth: 2)
            }
            .overlay(alignment: .topLeading) {
                if photo.representative {
                    Text("대표")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Color.mossPrimaryGreen, in: Capsule())
                        .padding(7)
                }
            }
            .overlay(alignment: .topTrailing) {
                if !photo.representative {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.mossPrimaryGreen : .white)
                        .background(Circle().fill(isSelected ? .white : Color.black.opacity(0.2)))
                        .padding(7)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(photo.representative ? "대표 사진" : (isSelected ? "선택된 매장 사진" : "매장 사진"))
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(Color.mossTextMuted)
            Text("등록된 사진이 없어요")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.mossTextPrimary)
            Text("사진 추가로 매장 분위기를 보여주세요.")
                .font(.system(size: 12))
                .foregroundStyle(Color.mossBrandSage)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private var selectionBar: some View {
        HStack(spacing: 8) {
            Text("\(selectedIDs.count)장 선택됨")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(Color.mossTextPrimary)
            Spacer()
            Button { selectedIDs = [] } label: {
                Text("선택 해제")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.mossBrandSage)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.mossLine, lineWidth: 1))
            }
            Button { isShowingDeleteConfirmation = true } label: {
                HStack(spacing: 6) {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 16, height: 16)
                    Text("선택 삭제")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.mossError, in: RoundedRectangle(cornerRadius: 10))
            }
            .disabled(viewModel.isSaving)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(Color.mossSurface, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.mossLine, lineWidth: 1))
    }

    private var notice: some View {
        HStack(spacing: 9) {
            Image("InfoReportInfo")
                .frame(width: 16, height: 16)
                .foregroundStyle(Color.mossPrimaryGreen)
            Text("사진 추가에서 여러 장을 한 번에 선택할 수 있어요. 추가 사진은 최대 10장, 한 장에 10MB까지 올릴 수 있어요. 대표 사진은 기본 정보 수정에서 변경해 주세요.")
                .font(.system(size: 12))
                .foregroundStyle(Color.mossPrimaryGreen)
                .lineSpacing(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(Color.mossSageSoft, in: RoundedRectangle(cornerRadius: 12))
    }

    /// 고른 사진을 JPEG로 바꿔 읽는다. HEIC가 섞여도 JPEG로 올리고 용량도 줄인다.
    private func loadImages(_ items: [PhotosPickerItem]) async -> [Data] {
        var images: [Data] = []
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self) else { continue }
            images.append(UIImage(data: data)?.jpegData(compressionQuality: 0.8) ?? data)
        }
        return images
    }
}

#Preview {
    MerchantPhotoManagementView(placeId: nil, storeName: "에이밍 스터디카페", onBack: {})
}
