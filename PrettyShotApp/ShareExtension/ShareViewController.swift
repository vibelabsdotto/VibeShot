import UIKit
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
    private let appGroupID = "group.com.prettyshot.shared"
    private var didCompleteRequest = false

    override func viewDidLoad() {
        super.viewDidLoad()
        handleSharedContent()
    }

    private func handleSharedContent() {
        guard let extensionContext = extensionContext,
              let inputItems = extensionContext.inputItems as? [NSExtensionItem] else {
            completeRequest()
            return
        }

        for item in inputItems {
            guard let attachments = item.attachments else { continue }

            for attachment in attachments {
                if attachment.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                    handleImageAttachment(attachment)
                    return
                }
            }
        }

        completeRequest()
    }

    private func handleImageAttachment(_ attachment: NSItemProvider) {
        loadImageData(from: attachment) { [weak self] imageData in
            guard let self else { return }
            guard let imageData, !imageData.isEmpty else {
                self.log("No image data received from share payload")
                self.completeRequest()
                return
            }

            self.saveAndOpenMainApp(imageData: imageData)
        }
    }

    private func loadImageData(
        from attachment: NSItemProvider,
        completion: @escaping (Data?) -> Void
    ) {
        let typeIdentifier = UTType.image.identifier

        attachment.loadDataRepresentation(forTypeIdentifier: typeIdentifier) { [weak self] data, error in
            if let data, !data.isEmpty {
                completion(data)
                return
            }

            if let error {
                self?.log("loadDataRepresentation failed: \(error.localizedDescription)")
            }
            self?.loadImageDataFromFileRepresentation(attachment: attachment, completion: completion)
        }
    }

    private func loadImageDataFromFileRepresentation(
        attachment: NSItemProvider,
        completion: @escaping (Data?) -> Void
    ) {
        let typeIdentifier = UTType.image.identifier

        attachment.loadFileRepresentation(forTypeIdentifier: typeIdentifier) { [weak self] url, error in
            if let error {
                self?.log("loadFileRepresentation failed: \(error.localizedDescription)")
            }

            if let url {
                do {
                    let data = try Data(contentsOf: url)
                    if !data.isEmpty {
                        completion(data)
                        return
                    }
                    self?.log("File representation returned empty data")
                } catch {
                    self?.log("Failed reading file representation: \(error.localizedDescription)")
                }
            }

            self?.loadImageDataFromImageObject(attachment: attachment, completion: completion)
        }
    }

    private func loadImageDataFromImageObject(
        attachment: NSItemProvider,
        completion: @escaping (Data?) -> Void
    ) {
        guard attachment.canLoadObject(ofClass: UIImage.self) else {
            completion(nil)
            return
        }

        attachment.loadObject(ofClass: UIImage.self) { [weak self] object, error in
            if let error {
                self?.log("loadObject(UIImage) failed: \(error.localizedDescription)")
            }

            guard let image = object as? UIImage,
                  let data = image.pngData(),
                  !data.isEmpty else {
                completion(nil)
                return
            }

            completion(data)
        }
    }

    private func saveAndOpenMainApp(imageData: Data) {
        guard let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else {
            log("Failed to access app group container: \(appGroupID)")
            completeRequest()
            return
        }

        let fileName = "shared_screenshot_\(UUID().uuidString).png"
        let fileURL = containerURL.appendingPathComponent(fileName)

        do {
            try imageData.write(to: fileURL, options: [.atomic])

            var components = URLComponents()
            components.scheme = "prettyshot"
            components.host = "open"
            components.queryItems = [URLQueryItem(name: "file", value: fileName)]

            if let url = components.url {
                openURL(url)
            } else {
                log("Failed to construct deep link URL")
                completeRequest()
            }
        } catch {
            log("Failed to save shared image: \(error.localizedDescription)")
            completeRequest()
        }
    }

    private func openURL(_ url: URL) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }

            if let extensionContext = self.extensionContext {
                extensionContext.open(url) { [weak self] success in
                    guard let self else { return }
                    if success {
                        self.completeRequest()
                        return
                    }

                    self.log("extensionContext.open failed for URL: \(url.absoluteString)")
                    self.openURLViaResponderChain(url)
                }
                return
            }

            self.openURLViaResponderChain(url)
        }
    }

    private func openURLViaResponderChain(_ url: URL) {
        var responder: UIResponder? = self
        while let current = responder {
            if let application = current as? UIApplication {
                application.open(url, options: [:]) { [weak self] success in
                    if !success {
                        self?.log("UIApplication.open failed for URL: \(url.absoluteString)")
                    }
                    self?.completeRequest()
                }
                return
            }
            responder = current.next
        }

        let selector = sel_registerName("openURL:")
        var responderChain: UIResponder? = self
        while let current = responderChain {
            if current.responds(to: selector) {
                current.perform(selector, with: url)
                completeRequest()
                return
            }
            responderChain = current.next
        }

        log("Unable to open URL via responder chain: \(url.absoluteString)")
        completeRequest()
    }

    private func completeRequest() {
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.didCompleteRequest else { return }
            self.didCompleteRequest = true
            self.extensionContext?.completeRequest(returningItems: nil)
        }
    }

    private func log(_ message: String) {
        print("[PrettyShotShareExtension] \(message)")
    }
}
