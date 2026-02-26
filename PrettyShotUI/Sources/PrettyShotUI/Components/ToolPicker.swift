import SwiftUI
import PrettyShotCore

/// Toolbar for selecting annotation tools
public struct ToolPicker: View {
    @Binding var selectedTool: AnnotationType?
    let availableTools: [AnnotationType]

    public init(
        selectedTool: Binding<AnnotationType?>,
        availableTools: [AnnotationType] = AnnotationType.allCases
    ) {
        self._selectedTool = selectedTool
        self.availableTools = availableTools
    }

    public var body: some View {
        HStack(spacing: Theme.Dimensions.smallSpacing) {
            ForEach(availableTools, id: \.self) { tool in
                ToolButton(
                    tool: tool,
                    isSelected: selectedTool == tool
                ) {
                    withAnimation(Theme.Animations.quick) {
                        if selectedTool == tool {
                            selectedTool = nil
                        } else {
                            selectedTool = tool
                        }
                    }
                }
            }
        }
        .padding(Theme.Dimensions.smallPadding)
        .background(Theme.Colors.secondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius))
    }
}

/// Individual tool button
struct ToolButton: View {
    let tool: AnnotationType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: tool.iconName)
                    .font(.system(size: Theme.Dimensions.iconSize, weight: .medium))
            }
        }
        .buttonStyle(ToolButtonStyle(isSelected: isSelected))
        .help(tool.displayName)
    }
}

/// Compact tool picker for mobile
public struct CompactToolPicker: View {
    @Binding var selectedTool: AnnotationType?
    @State private var showingPicker = false

    public init(selectedTool: Binding<AnnotationType?>) {
        self._selectedTool = selectedTool
    }

    public var body: some View {
        Menu {
            ForEach(AnnotationType.allCases, id: \.self) { tool in
                Button {
                    selectedTool = tool
                } label: {
                    Label(tool.displayName, systemImage: tool.iconName)
                }
            }

            Divider()

            Button {
                selectedTool = nil
            } label: {
                Label("Select", systemImage: "arrow.up.left.and.arrow.down.right")
            }
        } label: {
            HStack {
                Image(systemName: selectedTool?.iconName ?? "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: Theme.Dimensions.iconSize))
                Image(systemName: "chevron.down")
                    .font(.system(size: 12))
            }
            .padding(.horizontal, Theme.Dimensions.smallPadding)
            .padding(.vertical, Theme.Dimensions.smallSpacing)
            .background(Theme.Colors.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius))
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        ToolPicker(selectedTool: .constant(.highlight))

        CompactToolPicker(selectedTool: .constant(.rectangle))
    }
    .padding()
}
