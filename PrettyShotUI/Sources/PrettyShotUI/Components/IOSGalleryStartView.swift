#if os(iOS)
import SwiftUI
import Photos
import PrettyShotCore

struct IOSGalleryStartView: View {
    let onSelectImage: (PlatformImage) -> Void
    let onPermissionDenied: () -> Void
    let onOpenSettings: () -> Void
    let onPasteFromClipboard: () -> Void

    @State private var items: [PhotoLibraryRecentsProvider.Item] = []
    @State private var isLoading = true
    @State private var isLoadingImage = false
    @State private var permissionDenied = false
    @State private var errorMessage: String?
    @State private var hasNotifiedPermissionDenied = false

    private let provider = PhotoLibraryRecentsProvider()
    private let maxItems = 100

    var body: some View {
        VStack(spacing: Theme.Dimensions.spacing) {
            if isLoading {
                loadingState
            } else if permissionDenied {
                permissionState
            } else if items.isEmpty {
                emptyState
            } else {
                galleryGrid
            }
        }
        .padding(Theme.Dimensions.padding)
        .background(Theme.Colors.background)
        .task {
            await loadRecents()
        }
        .alert(
            "Import Failed",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { isPresented in
                    if !isPresented { errorMessage = nil }
                }
            ),
            actions: {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            },
            message: {
                Text(errorMessage ?? "Unknown error")
            }
        )
    }

    private var loadingState: some View {
        VStack(spacing: Theme.Dimensions.spacing) {
            ProgressView()
                .controlSize(.large)

            Text("Loading Recents...")
                .font(.headline)
                .foregroundStyle(Theme.Colors.text)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var permissionState: some View {
        VStack(spacing: Theme.Dimensions.spacing) {
            Image(systemName: "photo.badge.exclamationmark")
                .font(.system(size: 44))
                .foregroundStyle(Theme.Colors.secondaryText)

            Text("Photo Access Required")
                .font(.headline)
                .foregroundStyle(Theme.Colors.text)

            Text("Allow photo access in Settings to browse your recent screenshots.")
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.Colors.secondaryText)

            HStack(spacing: Theme.Dimensions.smallSpacing) {
                Button("Open Settings") {
                    onOpenSettings()
                }
                .buttonStyle(PrimaryButtonStyle())

                Button("Paste") {
                    onPasteFromClipboard()
                }
                .buttonStyle(SecondaryButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyState: some View {
        VStack(spacing: Theme.Dimensions.spacing) {
            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 44))
                .foregroundStyle(Theme.Colors.secondaryText)

            Text("No recent images")
                .font(.headline)
                .foregroundStyle(Theme.Colors.text)

            Text("Take a screenshot or import from clipboard.")
                .foregroundStyle(Theme.Colors.secondaryText)

            HStack(spacing: Theme.Dimensions.smallSpacing) {
                Button("Reload") {
                    Task { await loadRecents() }
                }
                .buttonStyle(SecondaryButtonStyle())

                Button("Paste") {
                    onPasteFromClipboard()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var galleryGrid: some View {
        GeometryReader { geometry in
            let side = thumbnailSide(for: geometry.size.width)

            ScrollView {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: side, maximum: side), spacing: Theme.Dimensions.smallSpacing)],
                    spacing: Theme.Dimensions.smallSpacing
                ) {
                    ForEach(items) { item in
                        Button {
                            Task {
                                await handleSelection(item)
                            }
                        } label: {
                            Image(uiImage: item.thumbnail)
                                .resizable()
                                .scaledToFill()
                                .frame(width: side, height: side)
                                .clipped()
                                .overlay {
                                    if isLoadingImage {
                                        ProgressView()
                                            .controlSize(.small)
                                            .padding(8)
                                            .background(.ultraThinMaterial)
                                            .clipShape(Capsule())
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius))
                                .overlay(
                                    RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius)
                                        .stroke(Theme.Colors.border, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(isLoadingImage)
                    }
                }
                .padding(.bottom, Theme.Dimensions.padding)
            }
        }
    }

    @MainActor
    private func loadRecents() async {
        isLoading = true
        permissionDenied = false

        let status = provider.authorizationStatus()
        let resolvedStatus: PHAuthorizationStatus

        switch status {
        case .authorized, .limited:
            resolvedStatus = status
        case .notDetermined:
            resolvedStatus = await provider.requestAuthorization()
        case .denied, .restricted:
            resolvedStatus = status
        @unknown default:
            resolvedStatus = .denied
        }

        guard resolvedStatus == .authorized || resolvedStatus == .limited else {
            isLoading = false
            permissionDenied = true
            if !hasNotifiedPermissionDenied {
                hasNotifiedPermissionDenied = true
                onPermissionDenied()
            }
            return
        }

        let thumbnailSide = thumbnailSide(for: UIScreen.main.bounds.width - (Theme.Dimensions.padding * 2))
        let loadedItems = await provider.loadRecentItems(
            limit: maxItems,
            thumbnailSize: CGSize(width: thumbnailSide * 2, height: thumbnailSide * 2)
        )

        items = loadedItems
        isLoading = false
    }

    @MainActor
    private func handleSelection(_ item: PhotoLibraryRecentsProvider.Item) async {
        isLoadingImage = true
        defer { isLoadingImage = false }

        guard let image = await provider.loadFullImage(for: item) else {
            errorMessage = "The selected image could not be loaded."
            return
        }

        onSelectImage(image)
    }

    private func thumbnailSide(for width: CGFloat) -> CGFloat {
        let columns = max(Int((width + Theme.Dimensions.smallSpacing) / 96), 3)
        let totalSpacing = CGFloat(columns - 1) * Theme.Dimensions.smallSpacing
        return floor((width - totalSpacing) / CGFloat(columns))
    }
}

#Preview {
    IOSGalleryStartView(
        onSelectImage: { _ in },
        onPermissionDenied: {},
        onOpenSettings: {},
        onPasteFromClipboard: {}
    )
}
#endif
