import SwiftUI
import PrettyShotCore

/// Panel for adjusting screenshot styling options
public struct StylingPanel: View {
    @Bindable var viewModel: EditorViewModel
    @State private var localExpandedSections: Set<StylingSection> = [.format]
    private var expandedSectionsBinding: Binding<Set<StylingSection>>?

    public init(viewModel: EditorViewModel) {
        self.viewModel = viewModel
        self.expandedSectionsBinding = nil
    }

    init(
        viewModel: EditorViewModel,
        expandedSections: Binding<Set<StylingSection>>
    ) {
        self.viewModel = viewModel
        self.expandedSectionsBinding = expandedSections
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: Theme.Dimensions.spacing) {
                // Format Section
                CollapsibleSection(
                    title: "Format",
                    icon: "aspectratio",
                    isExpanded: expandedSections.contains(.format)
                ) {
                    toggleSection(.format)
                } content: {
                    if let document = viewModel.document {
                        AspectRatioPicker(selectedAspectRatio: Binding(
                            get: { document.styling.aspectRatio },
                            set: { viewModel.updateAspectRatio($0) }
                        ))
                    }
                }

                // Background Section
                CollapsibleSection(
                    title: "Background",
                    icon: "rectangle.fill",
                    isExpanded: expandedSections.contains(.background)
                ) {
                    toggleSection(.background)
                } content: {
                    if let document = viewModel.document {
                        BackgroundPicker(selectedBackground: Binding(
                            get: { document.styling.background },
                            set: { viewModel.updateBackground($0) }
                        ))
                    }
                }

                // Corner Radius Section
                CollapsibleSection(
                    title: "Corners",
                    icon: "square.on.square",
                    isExpanded: expandedSections.contains(.corners)
                ) {
                    toggleSection(.corners)
                } content: {
                    CornerRadiusSlider(viewModel: viewModel)
                }

                // Border Section
                CollapsibleSection(
                    title: "Border",
                    icon: "line.3.horizontal",
                    isExpanded: expandedSections.contains(.border)
                ) {
                    toggleSection(.border)
                } content: {
                    BorderWidthSlider(viewModel: viewModel)
                }

                // Shadow Section
                CollapsibleSection(
                    title: "Shadow",
                    icon: "shadow",
                    isExpanded: expandedSections.contains(.shadow)
                ) {
                    toggleSection(.shadow)
                } content: {
                    ShadowPicker(viewModel: viewModel)
                }

                // Padding Section
                CollapsibleSection(
                    title: "Padding",
                    icon: "arrow.up.left.and.arrow.down.right",
                    isExpanded: expandedSections.contains(.padding)
                ) {
                    toggleSection(.padding)
                } content: {
                    PaddingSlider(viewModel: viewModel)
                }

                // Device Frame Section
                CollapsibleSection(
                    title: "Device Frame",
                    icon: "iphone",
                    isExpanded: expandedSections.contains(.deviceFrame)
                ) {
                    toggleSection(.deviceFrame)
                } content: {
                    DeviceFramePicker(viewModel: viewModel)
                }
            }
            .padding(Theme.Dimensions.padding)
        }
        #if os(macOS)
        .frame(width: Theme.Dimensions.sidebarWidth)
        #endif
    }

    private var expandedSections: Set<StylingSection> {
        resolvedExpandedSectionsBinding.wrappedValue
    }

    private var resolvedExpandedSectionsBinding: Binding<Set<StylingSection>> {
        if let expandedSectionsBinding {
            return expandedSectionsBinding
        }
        return $localExpandedSections
    }

    private func toggleSection(_ section: StylingSection) {
        withAnimation(Theme.Animations.standard) {
            var sections = expandedSections
            if sections.contains(section) {
                sections.remove(section)
            } else {
                sections.insert(section)
            }
            resolvedExpandedSectionsBinding.wrappedValue = sections
        }
    }
}

// MARK: - Styling Sections

enum StylingSection: String, CaseIterable {
    case format
    case background
    case corners
    case border
    case shadow
    case padding
    case deviceFrame
}

// MARK: - Collapsible Section

struct CollapsibleSection<Content: View>: View {
    let title: String
    let icon: String
    let isExpanded: Bool
    let toggleAction: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Dimensions.smallSpacing) {
            Button(action: toggleAction) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: Theme.Dimensions.smallIconSize))
                        .foregroundStyle(Theme.Colors.accent)
                        .frame(width: 24)

                    Text(title)
                        .font(.headline)
                        .foregroundStyle(Theme.Colors.text)

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded {
                content
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(Theme.Dimensions.smallPadding)
        .background(Theme.Gradients.panelSurface)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius)
                .stroke(Theme.Colors.border.opacity(0.55), lineWidth: 1)
        )
    }
}

// MARK: - Corner Radius Slider

struct CornerRadiusSlider: View {
    @Bindable var viewModel: EditorViewModel

    private let presets: [CGFloat] = [0, 8, 12, 16, 24, 32]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Dimensions.smallSpacing) {
            // Presets
            HStack(spacing: Theme.Dimensions.smallSpacing) {
                ForEach(presets, id: \.self) { value in
                    PresetButton(
                        label: value == 0 ? "None" : "\(Int(value))",
                        isSelected: viewModel.document?.styling.cornerRadius == value
                    ) {
                        viewModel.updateCornerRadius(value)
                    }
                }
            }

            // Custom slider
            if let document = viewModel.document {
                HStack {
                    Text("Custom")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)

                    Slider(
                        value: Binding(
                            get: { document.styling.cornerRadius },
                            set: { viewModel.updateCornerRadius($0) }
                        ),
                        in: 0...50
                    )

                    Text("\(Int(document.styling.cornerRadius))px")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                        .frame(width: 40, alignment: .trailing)
                }
            }
        }
    }
}

// MARK: - Border Width Slider

struct BorderWidthSlider: View {
    @Bindable var viewModel: EditorViewModel

    var body: some View {
        StrokeWidthControl(
            strokeWidth: Binding(
                get: { viewModel.annotationProperties.strokeWidth },
                set: { viewModel.updateStrokeWidth($0) }
            )
        )
    }
}

// MARK: - Shadow Picker

struct ShadowPicker: View {
    @Bindable var viewModel: EditorViewModel

    private let presets: [(name: String, style: CanvasShadow)] = [
        ("None", .none),
        ("Light", .light),
        ("Medium", .medium),
        ("Heavy", .heavy)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Dimensions.smallSpacing) {
            HStack(spacing: Theme.Dimensions.smallSpacing) {
                ForEach(presets, id: \.name) { preset in
                    PresetButton(
                        label: preset.name,
                        isSelected: viewModel.document?.styling.shadow == preset.style
                    ) {
                        viewModel.updateShadow(preset.style)
                    }
                }
            }
        }
    }
}

// MARK: - Padding Slider

struct PaddingSlider: View {
    @Bindable var viewModel: EditorViewModel

    private let presets: [(name: String, padding: EdgePadding)] = [
        ("None", .none),
        ("Small", .small),
        ("Default", .default),
        ("Large", .large)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Dimensions.smallSpacing) {
            HStack(spacing: Theme.Dimensions.smallSpacing) {
                ForEach(presets, id: \.name) { preset in
                    PresetButton(
                        label: preset.name,
                        isSelected: viewModel.document?.styling.padding == preset.padding
                    ) {
                        viewModel.updatePadding(preset.padding)
                    }
                }
            }

            // Custom slider for uniform padding
            if let document = viewModel.document {
                HStack {
                    Text("Custom")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)

                    Slider(
                        value: Binding(
                            get: { document.styling.padding.top },
                            set: { viewModel.updatePadding(EdgePadding(uniform: $0)) }
                        ),
                        in: 0...100
                    )

                    Text("\(Int(document.styling.padding.top))px")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                        .frame(width: 40, alignment: .trailing)
                }
            }
        }
    }
}

// MARK: - Device Frame Picker

struct DeviceFramePicker: View {
    @Bindable var viewModel: EditorViewModel
    @State private var selectedCategory: DeviceCategory = .phone

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Dimensions.smallSpacing) {
            // No frame option
            PresetButton(
                label: "No Frame",
                isSelected: viewModel.document?.styling.deviceFrame == nil
            ) {
                viewModel.updateDeviceFrame(nil)
            }

            // Category tabs
            HStack(spacing: Theme.Dimensions.smallSpacing) {
                ForEach([DeviceCategory.phone, .tablet, .mac], id: \.self) { category in
                    CategoryTab(
                        title: category.displayName,
                        isSelected: selectedCategory == category
                    ) {
                        withAnimation(Theme.Animations.quick) {
                            selectedCategory = category
                        }
                    }
                }
            }

            // Device options
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 100, maximum: 120))],
                spacing: Theme.Dimensions.smallSpacing
            ) {
                ForEach(devicesForCategory, id: \.self) { deviceType in
                    DeviceFrameButton(
                        deviceType: deviceType,
                        isSelected: viewModel.document?.styling.deviceFrame?.type == deviceType
                    ) {
                        viewModel.updateDeviceFrame(DeviceFrame(type: deviceType))
                    }
                }
            }
        }
    }

    private var devicesForCategory: [DeviceFrameType] {
        DeviceFrameType.allCases.filter { type in
            switch selectedCategory {
            case .phone: return type.isPhone
            case .tablet: return type.isTablet
            case .mac: return type.isMac
            case .all: return true
            }
        }
    }
}

// MARK: - Device Frame Button

struct DeviceFrameButton: View {
    let deviceType: DeviceFrameType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: deviceType.isPhone ? "iphone" : (deviceType.isTablet ? "ipad" : "laptopcomputer"))
                    .font(.system(size: 24))

                Text(deviceType.displayName)
                    .font(.caption2)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Dimensions.smallSpacing)
            .background(
                isSelected
                    ? Theme.Colors.accent.opacity(0.15)
                    : Theme.Colors.tertiaryBackground
            )
            .foregroundStyle(isSelected ? Theme.Colors.accent : Theme.Colors.text)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius)
                    .stroke(isSelected ? Theme.Colors.accent : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Preset Button

struct PresetButton: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, Theme.Dimensions.smallSpacing)
                .padding(.vertical, Theme.Dimensions.tinySpacing)
                .background(
                    isSelected
                        ? Theme.Colors.accent.opacity(0.15)
                        : Theme.Colors.tertiaryBackground
                )
                .foregroundStyle(isSelected ? Theme.Colors.accent : Theme.Colors.text)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    StylingPanel(viewModel: EditorViewModel())
}
