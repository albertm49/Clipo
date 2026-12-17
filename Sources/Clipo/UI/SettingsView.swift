import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Bindable var model: AppModel

    enum Tab: String { case general, shortcuts, privacy }

    /// Desenvolupament: `--settings=shortcuts` obre directament aquesta pestanya.
    @State private var tab: Tab = CommandLine.arguments
        .first { $0.hasPrefix("--settings=") }
        .flatMap { Tab(rawValue: String($0.dropFirst("--settings=".count))) } ?? .general

    var body: some View {
        TabView(selection: $tab) {
            GeneralSettings(model: model)
                .tabItem { Label("General", systemImage: "gearshape") }
                .tag(Tab.general)
            ShortcutSettings(model: model)
                .tabItem { Label("Dreceres", systemImage: "keyboard") }
                .tag(Tab.shortcuts)
            PrivacySettings(model: model)
                .tabItem { Label("Privadesa", systemImage: "hand.raised") }
                .tag(Tab.privacy)
        }
        .frame(width: 500)
        .onAppear { NSApp.activate() } // app de barra de menú: porta la finestra al davant
    }
}

// MARK: - General

private struct GeneralSettings: View {
    @Bindable var model: AppModel

    @AppStorage(Prefs.maxItems) private var maxItems = 100
    @AppStorage(Prefs.autoPaste) private var autoPaste = false
    @AppStorage(Prefs.retentionDays) private var retentionDays = 2
    @State private var language = AppLanguage.current

    @State private var axTrusted = PasteService.isAccessibilityTrusted
    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var loginNeedsApproval = LoginItem.requiresApproval

    var body: some View {
        Form {
            Section {
                Toggle("Obre Clipo en iniciar la sessió", isOn: Binding(
                    get: { launchAtLogin },
                    set: { on in
                        LoginItem.setEnabled(on)
                        launchAtLogin = LoginItem.isEnabled
                        loginNeedsApproval = LoginItem.requiresApproval
                    }
                ))
                if loginNeedsApproval {
                    HStack {
                        Label("Cal aprovar-ho a Configuració del Sistema", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Spacer()
                        Button("Obre") { LoginItem.openSystemSettings() }
                    }
                    .font(.callout)
                }

                Toggle("Captura el porta-retalls", isOn: $model.captureEnabled)
            }

            Section {
                // "Language" sempre en anglès i amb els noms dels idiomes en el seu idioma:
                // així es troba encara que l'app estigui en un idioma que no entens.
                Picker(selection: $language) {
                    ForEach(AppLanguage.allCases) { Text(verbatim: $0.nativeName).tag($0) }
                } label: {
                    Text(verbatim: "Language · Idioma")
                }
                .onChange(of: language) { _, new in AppLanguage.select(new) }

                if language != AppLanguage.launchedWith {
                    HStack {
                        Label("Cal tornar a obrir Clipo per canviar l'idioma.", systemImage: "arrow.clockwise")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Reinicia ara") { AppLanguage.relaunch() }
                    }
                    .font(.callout)
                }
            }

            Section("Historial") {
                Picker("Elements a l'historial", selection: $maxItems) {
                    ForEach(Prefs.maxItemsOptions, id: \.self) { Text("\($0)").tag($0) }
                }
                .onChange(of: maxItems) { model.store.applyLimit() }

                Picker("Esborra automàticament", selection: $retentionDays) {
                    ForEach(Prefs.retentionDaysOptions, id: \.self) { days in
                        Text(Self.retentionLabel(days)).tag(days)
                    }
                }
                .onChange(of: retentionDays) { model.store.removeExpired() }
            }

            Section {
                Toggle("Enganxa automàticament en seleccionar", isOn: $autoPaste)
                    .onChange(of: autoPaste) { _, on in
                        if on && !PasteService.isAccessibilityTrusted { PasteService.requestAccessibility() }
                    }
                HStack {
                    Label(axTrusted ? LocalizedStringKey("Permís d'Accessibilitat concedit") : LocalizedStringKey("Sense permís d'Accessibilitat"),
                          systemImage: axTrusted ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(axTrusted ? .green : .orange)
                    Spacer()
                    if !axTrusted {
                        Button("Obre la configuració") { PasteService.openAccessibilitySettings() }
                    }
                }
                .font(.callout)
            } header: {
                Text("Enganxar")
            } footer: {
                Text("Sense l'auto-enganxat, Retorn només copia l'element i després l'enganxes amb ⌘V. El permís d'Accessibilitat també el necessita la cua d'enganxar.")
            }
        }
        .formStyle(.grouped)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            axTrusted = PasteService.isAccessibilityTrusted
            launchAtLogin = LoginItem.isEnabled
            loginNeedsApproval = LoginItem.requiresApproval
        }
        .onAppear { axTrusted = PasteService.isAccessibilityTrusted }
    }

    private static func retentionLabel(_ days: Int) -> String {
        switch days {
        case 0: String(localized: "Mai")
        case 1: String(localized: "Després d'1 dia")
        default: String(localized: "Després de \(days) dies")
        }
    }
}

// MARK: - Dreceres

private struct ShortcutSettings: View {
    @Bindable var model: AppModel
    @State private var message: String?

    var body: some View {
        Form {
            Section {
                ForEach(ShortcutAction.allCases.filter(\.isGlobal)) { row($0) }
                if !model.failedHotKeys.isEmpty {
                    Label("Alguna drecera global no s'ha pogut activar: segurament una altra app ja la fa servir. Prova'n una altra.",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.orange)
                }
            } header: {
                Text("Des de qualsevol app")
            }

            Section {
                ForEach(ShortcutAction.allCases.filter { !$0.isGlobal }) { row($0) }
            } header: {
                Text("Dins del panell")
            } footer: {
                Text("Fixes: ↑↓ per navegar, ⇧↑↓ per seleccionar-ne diversos, esc per tornar enrere i ⌘1…⌘9 per enganxar directament.")
            }

            if let message {
                Label(message, systemImage: "info.circle")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Spacer()
                Button("Restaura les dreceres per defecte") {
                    model.shortcuts.resetAll()
                    message = nil
                }
                .disabled(model.shortcuts.isAllDefault)
            }
        }
        .formStyle(.grouped)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func row(_ action: ShortcutAction) -> some View {
        LabeledContent(action.title) {
            ShortcutRecorder(
                action: action,
                store: model.shortcuts,
                onRecordingChange: { recording in
                    // Mentre graves, les dreceres globals no s'han d'activar.
                    if recording { model.suspendHotKeys() } else { model.registerHotKeys() }
                },
                onMessage: { message = $0 }
            )
        }
    }
}

// MARK: - Privadesa

private struct PrivacySettings: View {
    @Bindable var model: AppModel

    @AppStorage(Prefs.skipSecrets) private var skipSecrets = true
    @State private var removedSecrets: Int?
    @State private var ignored = IgnoredApps.load()

    var body: some View {
        Form {
            Section {
                Toggle("Ignora possibles contrasenyes i claus", isOn: $skipSecrets)
                HStack {
                    Button("Esborra secrets ja desats") {
                        removedSecrets = model.store.removeSensitive()
                    }
                    if let removedSecrets {
                        Group {
                            if removedSecrets == 0 { Text("No n'hi havia cap") }
                            else { Text("S'han esborrat \(removedSecrets)") }
                        }
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Contrasenyes")
            } footer: {
                Text("El contingut que els gestors de contrasenyes marquen com a confidencial no es desa mai.")
            }

            Section {
                if ignored.isEmpty {
                    Text("Cap app ignorada").foregroundStyle(.secondary)
                }
                ForEach(ignored) { app in
                    HStack(spacing: 8) {
                        if let icon = IgnoredApps.icon(for: app.bundleID) {
                            Image(nsImage: icon).resizable().frame(width: 18, height: 18)
                        } else {
                            Image(systemName: "app.dashed").frame(width: 18, height: 18)
                        }
                        Text(IgnoredApps.displayName(for: app))
                        Spacer()
                        Button {
                            ignored.removeAll { $0 == app }
                            IgnoredApps.save(ignored)
                        } label: {
                            Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("Deixa d'ignorar \(app.name)")
                        .accessibilityLabel("Deixa d'ignorar \(app.name)")
                    }
                }
                Menu("Afegeix una app…") {
                    let running = runningApps
                    if !running.isEmpty {
                        Section("Obertes ara") {
                            ForEach(running) { app in
                                Button(app.name) { add(app) }
                            }
                        }
                    }
                    Divider()
                    Button("Tria una app…", action: chooseApp)
                }
                .fixedSize()
            } header: {
                Text("Apps ignorades")
            } footer: {
                Text("Clipo no desa res del que copiïs mentre una d'aquestes apps està al davant.")
            }

            Section {
                HStack {
                    Button("Neteja l'historial…") { model.confirmClearHistory() }
                    Button("Esborra-ho tot…", role: .destructive) { model.confirmClearHistory(includePinned: true) }
                }
            } footer: {
                Text("Tot es desa només en aquest Mac.")
            }
        }
        .formStyle(.grouped)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var runningApps: [IgnoredApp] {
        let ignoredIDs = Set(ignored.map(\.bundleID))
        let mine = Bundle.main.bundleIdentifier
        var seen = Set<String>()
        return NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app -> IgnoredApp? in
                guard let id = app.bundleIdentifier, id != mine, !ignoredIDs.contains(id),
                      seen.insert(id).inserted else { return nil }
                return IgnoredApp(bundleID: id, name: app.localizedName ?? id)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func add(_ app: IgnoredApp) {
        guard !ignored.contains(where: { $0.bundleID == app.bundleID }) else { return }
        ignored.append(app)
        IgnoredApps.save(ignored)
    }

    private func chooseApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = true
        panel.prompt = String(localized: "Ignora")
        guard panel.runModal() == .OK else { return }
        panel.urls.compactMap(IgnoredApps.app(at:)).forEach(add)
    }
}
