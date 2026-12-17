//
//  SettingsView.swift
//  RCZ_hymn_book
//
//  Created by Adrian Madhigi on 19/6/2025.
//

import SwiftUI

/// Reading settings. Opened from the Library (with About) or from the reader's text button.
struct SettingsView: View {
    var showsAbout = true

    @Environment(UserSettings.self) private var settings
    @Environment(HymnLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingReset = false

    var body: some View {
        @Bindable var settings = settings

        NavigationStack {
            Form {
                Section {
                    preview
                        .listRowInsets(EdgeInsets())
                }

                Section("Text") {
                    HStack {
                        Button {
                            settings.adjustFontSize(by: -2)
                        } label: {
                            Label("Smaller Text", systemImage: "textformat.size.smaller")
                                .labelStyle(.iconOnly)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(.rect)
                        }
                        .disabled(settings.fontSize <= UserSettings.fontSizeRange.lowerBound)

                        Spacer()
                        Text("\(Int(settings.fontSize)) pt")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                        Spacer()

                        Button {
                            settings.adjustFontSize(by: 2)
                        } label: {
                            Label("Larger Text", systemImage: "textformat.size.larger")
                                .labelStyle(.iconOnly)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(.rect)
                        }
                        .disabled(settings.fontSize >= UserSettings.fontSizeRange.upperBound)
                    }
                    .font(.title3)
                    .buttonStyle(.borderless)

                    Picker("Font", selection: $settings.fontFamily) {
                        ForEach(FontFamily.allCases) { font in
                            Text(font.displayName).tag(font)
                        }
                    }

                    VStack(alignment: .leading) {
                        LabeledContent("Line Spacing", value: "\(Int(settings.lineSpacing)) pt")
                        Slider(value: $settings.lineSpacing, in: UserSettings.lineSpacingRange, step: 1)
                    }

                    Toggle("Verse Numbers", isOn: $settings.showVerseNumbers)
                }

                Section("Page Color") {
                    HStack {
                        ForEach(BackgroundTheme.allCases) { theme in
                            themeSwatch(theme)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Toggle("Keep Screen On While Reading", isOn: $settings.keepScreenOn)
                } footer: {
                    Text("Stops the screen dimming during a service.")
                }

                if showsAbout {
                    Section("About") {
                        VStack(spacing: 10) {
                            Image("RCZLogo")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 120, height: 120)
                                .clipShape(.circle)
                                .accessibilityLabel("Reformed Church in Zimbabwe logo")
                            Text("Reformed Church in Zimbabwe")
                                .font(.headline)
                            Text("Kuda kwenyu ngakuitwe")
                                .font(.subheadline.italic())
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        LabeledContent("Version", value: Self.appVersion)
                        ForEach(HymnBook.allCases) { book in
                            LabeledContent(book.title, value: "\(library.hymns(in: book).count)")
                        }
                    }
                }

                Section {
                    Button("Reset Reading Settings", role: .destructive) {
                        confirmingReset = true
                    }
                }
            }
            .navigationTitle(showsAbout ? "Settings" : "Text Options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Reset reading settings?", isPresented: $confirmingReset, titleVisibility: .visible) {
                Button("Reset", role: .destructive) {
                    withAnimation { settings.resetToDefaults() }
                }
            }
        }
    }

    private var preview: some View {
        let theme = settings.backgroundTheme
        return VStack(alignment: .leading, spacing: 10) {
            Text("Mwoyo wangu unofara sei")
                .font(settings.titleFont())
                .foregroundStyle(theme.textColor)
            Text("Mwoyo wangu unofara sei,\nJesu unondida ndingaonga nei?")
                .font(settings.bodyFont())
                .lineSpacing(settings.lineSpacing)
                .foregroundStyle(theme.textColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(theme.backgroundColor)
        .animation(.snappy, value: settings.fontSize)
        .accessibilityHidden(true)
    }

    private func themeSwatch(_ theme: BackgroundTheme) -> some View {
        let selected = settings.backgroundTheme == theme
        return Button {
            withAnimation(.snappy) { settings.backgroundTheme = theme }
        } label: {
            VStack(spacing: 6) {
                Circle()
                    .fill(theme == .system ? AnyShapeStyle(LinearGradient(colors: [.white, .black], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(theme.backgroundColor))
                    .overlay(Circle().strokeBorder(selected ? Color.accentColor : .secondary.opacity(0.3), lineWidth: selected ? 3 : 1))
                    .frame(width: 40, height: 40)
                Text(theme.displayName)
                    .font(.caption)
                    .foregroundStyle(selected ? .primary : .secondary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(theme.displayName) page color")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private static var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}

#Preview {
    SettingsView()
        .environment(UserSettings())
        .environment(HymnLibrary())
}
