import SwiftUI
import PrettyShotCore

struct StyleDetailBar: View {
    @Bindable var viewModel: EditorViewModel
    let selectedSection: EditorStyleSection

    private let compactBackgrounds: [CanvasBackground] = {
        var result: [CanvasBackground] = [.solidColor(.white), .solidColor(.black)]
        result += GradientStyle.presets.map { .gradient($0) }
        result.append(.transparent)
        return result
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Dimensions.tinySpacing + 2) {
            Text(selectedSection.title)
                .font(.caption2)
                .foregroundStyle(Theme.Colors.secondaryText)

            if viewModel.document == nil {
                Text("Import an image to edit styling.")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
            } else {
                detailContent
            }
        }
        .padding(.horizontal, Theme.Dimensions.smallPadding)
        .padding(.vertical, Theme.Dimensions.smallSpacing)
        .frame(maxWidth: .infinity, minHeight: 76, maxHeight: 98, alignment: .leading)
        .background(Theme.Colors.secondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius)
                .stroke(Theme.Colors.border, lineWidth: 1)
        )
    }

    @ViewBuilder
    private var detailContent: some View {
        switch selectedSection {
        case .presets:
            presetsRow
        case .format:
            formatRow
        case .background:
            compactBackgroundStrip
        case .corners:
            cornerSlider
        case .border:
            borderSlider
        case .shadow:
            shadowRow
        case .padding:
            paddingRow
        case .noise:
            noiseSlider
        case .frame:
            frameRow
        }
    }

    private var presetsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Dimensions.smallSpacing) {
                #if os(macOS)
                let orderedPresets = StylePreset.presets(for: .mac) + StylePreset.presets(for: .phone)
                #else
                let orderedPresets = StylePreset.presets
                #endif
                ForEach(orderedPresets) { preset in
                    Button {
                        viewModel.applyStylePreset(preset)
                    } label: {
                        VStack(spacing: 4) {
                            compactBackgroundTile(preset.background)
                                .frame(width: 44, height: 44)
                                .overlay {
                                    if let frame = preset.deviceFrame {
                                        Image(systemName: frame.type == .phone ? "iphone" : "macbook")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(.white)
                                            .shadow(radius: 2)
                                    }
                                }
                                .overlay(alignment: .bottomTrailing) {
                                    if let ratio = preset.aspectRatio {
                                        Text(ratio.shortLabel)
                                            .font(.system(size: 7, weight: .bold))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 2)
                                            .padding(.vertical, 1)
                                            .background(.black.opacity(0.55))
                                            .clipShape(RoundedRectangle(cornerRadius: 2))
                                            .padding(2)
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(
                                            isPresetSelected(preset) ? Theme.Colors.accent : Theme.Colors.border,
                                            lineWidth: isPresetSelected(preset) ? 2 : 1
                                        )
                                )
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func isPresetSelected(_ preset: StylePreset) -> Bool {
        guard let doc = viewModel.document else { return false }
        let frameMatch = doc.styling.background == preset.background && doc.styling.deviceFrame == preset.deviceFrame
        let ratioMatch = preset.aspectRatio == nil || doc.styling.aspectRatio == preset.aspectRatio
        return frameMatch && ratioMatch
    }

    private var formatRow: some View {
        AspectRatioPicker(selectedAspectRatio: Binding(
            get: { viewModel.document?.styling.aspectRatio },
            set: { viewModel.updateAspectRatio($0) }
        ))
    }

    private var compactBackgroundStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Dimensions.smallSpacing) {
                ForEach(compactBackgrounds, id: \.self) { background in
                    Button {
                        viewModel.updateBackground(background)
                    } label: {
                        compactBackgroundTile(background)
                            .frame(width: 34, height: 34)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(
                                        currentBackground == background ? Theme.Colors.accent : Theme.Colors.border,
                                        lineWidth: currentBackground == background ? 2 : 1
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private func compactBackgroundTile(_ background: CanvasBackground) -> some View {
        switch background {
        case .solidColor(let color):
            Rectangle().fill(color.swiftUIColor)
        case .gradient(let gradient):
            LinearGradient(
                colors: gradient.colors.map { $0.swiftUIColor },
                startPoint: UnitPoint(x: gradient.startPoint.x, y: gradient.startPoint.y),
                endPoint: UnitPoint(x: gradient.endPoint.x, y: gradient.endPoint.y)
            )
        case .wallpaper(let type):
            LinearGradient(
                colors: type.legacyFallbackGradient.colors.map { $0.swiftUIColor },
                startPoint: UnitPoint(x: type.legacyFallbackGradient.startPoint.x, y: type.legacyFallbackGradient.startPoint.y),
                endPoint: UnitPoint(x: type.legacyFallbackGradient.endPoint.x, y: type.legacyFallbackGradient.endPoint.y)
            )
        case .transparent:
            TransparencyPattern()
        }
    }

    private var cornerSlider: some View {
        HStack(spacing: Theme.Dimensions.smallSpacing) {
            Image(systemName: "squareshape.squareshape.dotted")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.Colors.secondaryText)

            Slider(
                value: Binding(
                    get: { viewModel.document?.styling.cornerRadius ?? 0 },
                    set: { viewModel.updateCornerRadius($0) }
                ),
                in: 0...50
            )

            Text("\(Int(viewModel.document?.styling.cornerRadius ?? 0))")
                .font(.caption2)
                .foregroundStyle(Theme.Colors.secondaryText)
                .frame(width: 28, alignment: .trailing)
        }
    }

    private var borderSlider: some View {
        HStack(spacing: Theme.Dimensions.smallSpacing) {
            Image(systemName: "line.3.horizontal")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.Colors.secondaryText)

            Slider(
                value: Binding(
                    get: { viewModel.annotationProperties.strokeWidth },
                    set: { viewModel.updateStrokeWidth($0) }
                ),
                in: AnnotationProperties.strokeWidthRange
            )

            Text("\(Int(viewModel.annotationProperties.strokeWidth))")
                .font(.caption2)
                .foregroundStyle(Theme.Colors.secondaryText)
                .frame(width: 28, alignment: .trailing)
        }
    }

    private var shadowRow: some View {
        let shadowPresets: [(String, CanvasShadow)] = [
            ("None", .none),
            ("Light", .light),
            ("Med", .medium),
            ("Heavy", .heavy)
        ]

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Dimensions.smallSpacing) {
                ForEach(shadowPresets, id: \.0) { label, value in
                    compactChip(label: label, isSelected: viewModel.document?.styling.shadow == value) {
                        viewModel.updateShadow(value)
                    }
                }
            }
        }
    }

    private var paddingRow: some View {
        let presets: [(String, EdgePadding)] = [
            ("None", .none),
            ("Small", .small),
            ("Default", .default),
            ("Large", .large)
        ]

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Dimensions.smallSpacing) {
                ForEach(presets, id: \.0) { label, value in
                    compactChip(label: label, isSelected: viewModel.document?.styling.padding == value) {
                        viewModel.updatePadding(value)
                    }
                }
            }
        }
    }

    private var noiseSlider: some View {
        HStack(spacing: Theme.Dimensions.smallSpacing) {
            Image(systemName: "dot.radiowaves.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.Colors.secondaryText)

            Slider(
                value: Binding(
                    get: { viewModel.document?.styling.noiseIntensity ?? 0 },
                    set: { viewModel.updateNoiseIntensity($0) }
                ),
                in: 0...1
            )

            Text("\(Int((viewModel.document?.styling.noiseIntensity ?? 0) * 100))%")
                .font(.caption2)
                .foregroundStyle(Theme.Colors.secondaryText)
                .frame(width: 32, alignment: .trailing)
        }
    }

    private var frameRow: some View {
        HStack(spacing: Theme.Dimensions.smallSpacing) {
            compactChip(
                label: "No Frame",
                isSelected: viewModel.document?.styling.deviceFrame == nil
            ) {
                viewModel.updateDeviceFrame(nil)
            }

            compactChip(
                label: "Phone",
                isSelected: viewModel.document?.styling.deviceFrame?.type == .phone
            ) {
                viewModel.updateDeviceFrame(DeviceFrame(type: .phone))
            }

            compactChip(
                label: "Mac",
                isSelected: viewModel.document?.styling.deviceFrame?.type == .mac
            ) {
                viewModel.updateDeviceFrame(DeviceFrame(type: .mac))
            }
        }
    }

    private var currentBackground: CanvasBackground {
        viewModel.document?.styling.background ?? .solidColor(.white)
    }

    private func compactChip(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.caption2)
                .fontWeight(.semibold)
                .padding(.horizontal, Theme.Dimensions.smallSpacing + 2)
                .padding(.vertical, Theme.Dimensions.tinySpacing + 2)
                .background(isSelected ? Theme.Colors.accent.opacity(0.2) : Theme.Colors.tertiaryBackground)
                .foregroundStyle(isSelected ? Theme.Colors.accent : Theme.Colors.text)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    StyleDetailBar(viewModel: EditorViewModel(), selectedSection: .format)
        .padding()
}
