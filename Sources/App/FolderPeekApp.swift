import SwiftUI
import AppKit

@main
struct FolderPeekApp: App {
    var body: some Scene {
        WindowGroup("Folder Peek") {
            RootView(settings: AppSettings.shared)
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 460, height: 600)
    }
}

struct RootView: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        TabView {
            GeneralTab()
                .tabItem { Label("General", systemImage: "gearshape.fill") }
            QuickLookTab(settings: settings)
                .tabItem { Label("Quick Look", systemImage: "binoculars.fill") }
        }
        .frame(width: 460, height: 600)
    }
}

// MARK: - General

struct GeneralTab: View {
    private let settingsURL = URL(string: "x-apple.systempreferences:com.apple.ExtensionsPreferences")

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                // Hero panel with the app icon
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.primary.opacity(0.06))
                    .frame(height: 230)
                    .overlay(
                        Image(nsImage: NSApp.applicationIconImage)
                            .resizable()
                            .interpolation(.high)
                            .frame(width: 150, height: 150)
                    )

                VStack(alignment: .leading, spacing: 6) {
                    Text("How to Use").font(.system(size: 13, weight: .bold))
                    Text("Select a folder or archive, then press **Space** or **Command + Y** to preview its contents with Quick Look.")
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("How to Set Up").font(.system(size: 13, weight: .bold))

                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        stepNumber(1)
                        HStack(spacing: 5) {
                            Text("Open")
                            Button {
                                if let settingsURL { NSWorkspace.shared.open(settingsURL) }
                            } label: {
                                Text("↗ System Settings").fontWeight(.semibold)
                            }
                            .buttonStyle(.link)
                        }
                    }
                    step(2, "Navigate to **General → Login Items & Extensions → Extensions**")
                    step(3, "Locate the **Folder Peek** extension and click its info button ⓘ")
                    step(4, "Make sure the extension is turned on")
                }

                Spacer(minLength: 0)
            }
            .padding(20)
        }
    }

    private func step(_ n: Int, _ markdown: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            stepNumber(n)
            Text(.init(markdown))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func stepNumber(_ n: Int) -> some View {
        Text("\(n).")
            .monospacedDigit()
            .frame(width: 14, alignment: .leading)
    }
}

// MARK: - Quick Look

struct QuickLookTab: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        Form {
            Section {
                Picker("Preview Files as", selection: $settings.previewAsGrid) {
                    Text("List").tag(false)
                    Text("Grid").tag(true)
                }
                .pickerStyle(.segmented)
                .fixedSize()

                Toggle("Show Hidden Files", isOn: $settings.showHiddenFiles)
                Toggle("Show File Extensions", isOn: $settings.showExtensions)

                LabeledContent("Displayed Folder Depth") {
                    HStack(spacing: 6) {
                        Text("\(settings.folderDepth)").monospacedDigit()
                        Stepper("", value: $settings.folderDepth, in: 1...10)
                            .labelsHidden()
                    }
                }
            } header: {
                Text("Preferences")
            } footer: {
                Text("The greater the previewed folder depth, the slower the preview will load. This has no effect when the preview is displayed as Grid: Only Lists can be expanded.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
            }

            Section {
                Toggle("Show Summary", isOn: $settings.showSummary)
                Toggle("Show Path Bar", isOn: $settings.showPathBar)

                Picker("Icon Size", selection: $settings.iconSize) {
                    Text("Small").tag(0)
                    Text("Regular").tag(1)
                    Text("Large").tag(2)
                }
                .pickerStyle(.segmented)
                .fixedSize()

                Toggle("Show Thumbnails", isOn: $settings.showThumbnails)
            } header: {
                Text("Appearance")
            } footer: {
                Text("Showing thumbnails may slow down Quick Look. They're available for folders only, not archives (which would need to be unpacked). For security and performance, previews are limited to a folder's top level.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
            }
        }
        .formStyle(.grouped)
        .toggleStyle(.switch)
    }
}
