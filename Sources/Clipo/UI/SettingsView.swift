import SwiftUI

struct SettingsView: View {
    @Bindable var model: AppModel

    @AppStorage(Prefs.maxItems) private var maxItems = 100
    @AppStorage(Prefs.skipSecrets) private var skipSecrets = true
    @AppStorage(Prefs.autoPaste) private var autoPaste = false
    @AppStorage(Prefs.retentionDays) private var retentionDays = 2

    @State private var axTrusted = PasteService.isAccessibilityTrusted
    @State private var removedSecrets: Int?
    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var loginNeedsApproval = LoginItem.requiresApproval

    var body: some View {
        Form {
            Section("General") {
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

                Toggle("Captura el portapapers", isOn: $model.captureEnabled)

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

                LabeledContent("Obre l'historial", value: "⌘⇧V")
            }

            Section {
                Toggle("Enganxa automàticament en seleccionar", isOn: $autoPaste)
                    .onChange(of: autoPaste) { _, on in
                        if on && !PasteService.isAccessibilityTrusted { PasteService.requestAccessibility() }
                    }
                if autoPaste {
                    HStack {
                        Label(axTrusted ? "Permís d'Accessibilitat concedit" : "Cal permís d'Accessibilitat",
                              systemImage: axTrusted ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(axTrusted ? .green : .orange)
                        Spacer()
                        if !axTrusted {
                            Button("Obre la configuració") { PasteService.openAccessibilitySettings() }
                        }
                    }
                    .font(.callout)
                }
            } header: {
                Text("Enganxar")
            } footer: {
                Text("Sense aquesta opció, Retorn només copia l'element: després l'enganxes amb ⌘V.")
            }

            Section {
                Toggle("Ignora possibles contrasenyes i claus", isOn: $skipSecrets)
                HStack {
                    Button("Esborra secrets ja desats") {
                        removedSecrets = model.store.removeSensitive()
                    }
                    if let removedSecrets {
                        Text(removedSecrets == 0 ? "No n'hi havia cap" : "S'han esborrat \(removedSecrets)")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                HStack {
                    Button("Neteja l'historial…") { model.confirmClearHistory() }
                    Button("Esborra-ho tot…", role: .destructive) { model.confirmClearHistory(includePinned: true) }
                }
            } header: {
                Text("Privadesa")
            } footer: {
                Text("Tot es desa només en aquest Mac. El contingut que els gestors de contrasenyes marquen com a confidencial no es desa mai.")
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            NSApp.activate() // app de barra de menú: porta la finestra al davant
            axTrusted = PasteService.isAccessibilityTrusted
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            axTrusted = PasteService.isAccessibilityTrusted
            launchAtLogin = LoginItem.isEnabled
            loginNeedsApproval = LoginItem.requiresApproval
        }
    }

    private static func retentionLabel(_ days: Int) -> String {
        switch days {
        case 0: "Mai"
        case 1: "Després d'1 dia"
        default: "Després de \(days) dies"
        }
    }
}
