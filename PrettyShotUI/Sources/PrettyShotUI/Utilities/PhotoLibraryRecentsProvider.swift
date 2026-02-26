#if os(iOS)
import Foundation
import Photos
import UIKit
import PrettyShotCore

final class PhotoLibraryRecentsProvider {
    struct Item: Identifiable {
        let asset: PHAsset
        let thumbnail: UIImage

        var id: String {
            asset.localIdentifier
        }
    }

    private let imageManager = PHCachingImageManager()

    func authorizationStatus() -> PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    func requestAuthorization() async -> PHAuthorizationStatus {
        await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
                continuation.resume(returning: status)
            }
        }
    }

    func loadRecentItems(limit: Int, thumbnailSize: CGSize) async -> [Item] {
        let assets = fetchRecentAssets(limit: limit)
        guard !assets.isEmpty else { return [] }

        imageManager.startCachingImages(
            for: assets,
            targetSize: thumbnailSize,
            contentMode: .aspectFill,
            options: thumbnailOptions
        )

        var items: [Item] = []
        items.reserveCapacity(assets.count)

        for asset in assets {
            if let image = await requestImage(
                for: asset,
                targetSize: thumbnailSize,
                contentMode: .aspectFill,
                options: thumbnailOptions
            ) {
                items.append(Item(asset: asset, thumbnail: image))
            }
        }

        return items
    }

    func loadFullImage(for item: Item) async -> PlatformImage? {
        await requestImage(
            for: item.asset,
            targetSize: PHImageManagerMaximumSize,
            contentMode: .aspectFit,
            options: fullImageOptions
        )
    }

    private func fetchRecentAssets(limit: Int) -> [PHAsset] {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = limit

        let result = PHAsset.fetchAssets(with: .image, options: options)
        var assets: [PHAsset] = []
        assets.reserveCapacity(result.count)

        result.enumerateObjects { asset, _, _ in
            assets.append(asset)
        }

        return assets
    }

    private func requestImage(
        for asset: PHAsset,
        targetSize: CGSize,
        contentMode: PHImageContentMode,
        options: PHImageRequestOptions
    ) async -> UIImage? {
        await withCheckedContinuation { continuation in
            var didResume = false

            imageManager.requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: contentMode,
                options: options
            ) { image, info in
                if didResume { return }

                let cancelled = (info?[PHImageCancelledKey] as? NSNumber)?.boolValue ?? false
                let isDegraded = (info?[PHImageResultIsDegradedKey] as? NSNumber)?.boolValue ?? false

                if cancelled {
                    didResume = true
                    continuation.resume(returning: nil)
                    return
                }

                if isDegraded {
                    return
                }

                didResume = true
                continuation.resume(returning: image)
            }
        }
    }

    private var thumbnailOptions: PHImageRequestOptions {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .fast
        options.isSynchronous = false
        options.isNetworkAccessAllowed = true
        return options
    }

    private var fullImageOptions: PHImageRequestOptions {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .none
        options.isSynchronous = false
        options.isNetworkAccessAllowed = true
        return options
    }
}
#endif
