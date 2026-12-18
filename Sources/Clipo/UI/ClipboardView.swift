import SwiftUI

/// Contingut de la finestra flotant.
struct ClipboardView: View {
    @Bindable var vm: PanelViewModel
    var model: AppModel
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            searchHeader
            filterBar
            if !model.captureEnabled { pausedBanner }
            Divider().overlay(Theme.hairline)
            content
            Divider().overlay(Theme.hairline)
            footer
        }
        .overlay(
            // Vora fina perquè el panell es retalli bé sobre fons semblants.
            RoundedRectangle(cornerRadius: PanelController.cornerRadius, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 1)
        )
        .onAppear { searchFocused = true }
        .onChange(of: vm.focusToken) { searchFocused = true }
    }

    // MARK: - Capçalera

    private var searchHeader: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            TextField("Cerca a l'historial…", text: $vm.query)
                .textFieldStyle(.plain)
                .font(.system(size: 17))
                .focused($searchFocused)
                .accessibilityLabel("Cerca a l'historial")

            if !vm.query.isEmpty {
                Button { vm.query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .help("Esborra la cerca (esc)")
                .accessibilityLabel("Esborra la cerca")
            }

            CaptureStatusButton(isOn: model.captureEnabled) {
                model.captureEnabled.toggle()
            }

            Button { SettingsWindow.show() } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Configuració (⌘,)")
            .accessibilityLabel("Configuració")
        }
        .padding(.horizontal, 16)
        .frame(height: 54)
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(KindFilter.allCases) { filter in
                    FilterChip(filter: filter, isSelected: vm.filter == filter) {
                        vm.filter = filter
                    }
                }
            }
            .padding(.horizontal, 14)
        }
        .padding(.bottom, 10)
    }

    private var pausedBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "pause.circle.fill").foregroundStyle(.orange)
            Text("Captura en pausa: no es desaran elements nous.")
                .foregroundStyle(.secondary)
            Spacer()
            Button("Reprèn") { model.captureEnabled = true }
                .buttonStyle(.link)
        }
        .font(.system(size: 12))
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .background(Color.orange.opacity(0.08))
    }

    // MARK: - Llista

    @ViewBuilder
    private var content: some View {
        if vm.isPreviewing, let item = vm.selectedItem {
            ClipPreview(item: item, imageURL: model.store.imageURL(for: item),
                        onCopyText: { vm.copyText(of: item) },
                        isEditing: vm.isEditing,
                        draft: $vm.draft,
                        onEdit: { vm.startEditing() },
                        onSave: { vm.saveEdit() },
                        onCancel: { vm.cancelEdit() })
        } else {
            list
        }
    }

    @ViewBuilder
    private var list: some View {
        let pinned = vm.pinnedItems
        let recent = vm.recentItems

        if !vm.hasAnyItems {
            EmptyStateView(
                symbol: "doc.on.clipboard",
                title: "Encara no hi ha res",
                message: "Copia qualsevol cosa amb ⌘C i apareixerà aquí."
            )
        } else if pinned.isEmpty && recent.isEmpty {
            EmptyStateView(
                symbol: "magnifyingglass",
                title: vm.query.isEmpty ? "Cap element en aquest filtre" : "Cap resultat per «\(vm.query)»",
                message: "Prova amb una altra paraula o mira tot l'historial.",
                actionTitle: vm.filter == .all ? nil : "Mostra-ho tot",
                action: { vm.filter = .all }
            )
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        let showHeaders = !pinned.isEmpty && !recent.isEmpty
                        if !pinned.isEmpty {
                            if showHeaders { SectionHeader(title: "Fixats") }
                            rows(pinned, offset: 0)
                        }
                        if !recent.isEmpty {
                            if showHeaders { SectionHeader(title: "Recents") }
                            rows(recent, offset: pinned.count)
                        }
                    }
                    .padding(8)
                }
                .scrollIndicators(.automatic)
                .onChange(of: vm.selectedID) { _, id in
                    guard let id else { return }
                    proxy.scrollTo(id) // anchor nil → desplaçament mínim
                }
            }
        }
    }

    private func rows(_ items: [ClipItem], offset: Int) -> some View {
        ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
            let position = offset + index
            ClipRow(
                item: item,
                shortcutIndex: position < 9 ? position + 1 : nil,
                isSelected: vm.selectedID == item.id,
                isMarked: vm.marked.contains(item.id),
                imageURL: model.store.imageURL(for: item),
                onActivate: {
                    // ⌘clic marca/desmarca, ⇧clic marca un rang; clic normal enganxa.
                    let flags = NSEvent.modifierFlags
                    if flags.contains(.command) { vm.toggleMark(item) }
                    else if flags.contains(.shift) { vm.markRange(to: item) }
                    else if !vm.marked.isEmpty { vm.toggleMark(item) }
                    else { vm.activate(item) }
                },
                onToggleMark: { vm.toggleMark(item) },
                onPaste: { vm.clearMarks(); vm.activate(item) },
                onTogglePin: { vm.togglePin(item) },
                onDelete: { vm.delete(item.id) },
                onSaveImage: { vm.saveImage(item) },
                onPreview: { vm.selectedID = item.id; vm.isPreviewing = true },
                onCopyText: { vm.copyText(of: item) }
            )
            .id(item.id)
        }
    }

    // MARK: - Peu

    private var footer: some View {
        let autoPaste = UserDefaults.standard.bool(forKey: Prefs.autoPaste)
        let selected = vm.selectedItem
        return HStack(spacing: 14) {
            if vm.isEditing {
                KeyHint(key: "⌘↩", label: "Desa")
                Spacer()
                KeyHint(key: "esc", label: "Cancel·la")
            } else if vm.isPreviewing {
                KeyHint(key: "↑↓", label: "Canvia")
                hint(.paste, autoPaste ? "Enganxa" : "Copia")
                if vm.canEditSelected { hint(.edit, "Edita") }
                if selected?.hasRecognizedText == true { hint(.copyText, "Copia el text") }
                if selected?.kind == .image { hint(.save, "Desa") }
                Spacer()
                KeyHint(key: "esc", label: "Torna a la llista")
            } else if vm.marked.isEmpty {
                KeyHint(key: "↑↓", label: "Navega")
                hint(.paste, autoPaste ? "Enganxa" : "Copia")
                hint(.preview, "Vista prèvia")
                KeyHint(key: "⇧↑↓", label: "Diversos")
                if selected?.hasRecognizedText == true { hint(.copyText, "Text") }
                Spacer()
                KeyHint(key: "esc", label: "Tanca")
            } else {
                Label("\(vm.marked.count) seleccionats", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                hint(.paste, autoPaste ? "Enganxa-ho tot" : "Copia-ho tot")
                hint(.queue, "En cua")
                if vm.markedImageCount > 0 { hint(.save, "Desa-les") }
                Spacer()
                KeyHint(key: "esc", label: "Desmarca")
            }
        }
        .lineLimit(1)
        .padding(.horizontal, 14)
        .frame(height: 34)
        .animation(Theme.quick, value: vm.marked.isEmpty)
    }

    /// Pista del peu amb la drecera configurada (si l'acció no en té, no es mostra).
    @ViewBuilder
    private func hint(_ action: ShortcutAction, _ label: LocalizedStringKey) -> some View {
        if let key = model.shortcuts.display(action) {
            KeyHint(key: key, label: label)
        }
    }
}

// MARK: - Components petits

private struct SectionHeader: View {
    let title: LocalizedStringKey
    var body: some View {
        Text(title)
            .textCase(.uppercase)
            .font(.system(size: 10.5, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(.tertiary)
            .padding(.horizontal, 10)
            .padding(.top, 8)
            .padding(.bottom, 2)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct FilterChip: View {
    let filter: KindFilter
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Label(filter.label, systemImage: filter.symbol)
                .labelStyle(.titleAndIcon)
                .font(.system(size: 11.5, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                .padding(.horizontal, 10)
                .frame(height: 24)
                .background(
                    Capsule().fill(isSelected
                                   ? Color.accentColor.opacity(0.16)
                                   : Color.primary.opacity(isHovering ? 0.08 : 0.045))
                )
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct CaptureStatusButton: View {
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle()
                    .fill(isOn ? Color.green : Color.orange)
                    .frame(width: 7, height: 7)
                Text(isOn ? LocalizedStringKey("Capturant") : LocalizedStringKey("En pausa"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 9)
            .frame(height: 24)
            .background(Capsule().fill(Color.primary.opacity(0.05)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(isOn ? LocalizedStringKey("Pausa la captura") : LocalizedStringKey("Reprèn la captura"))
        .accessibilityLabel(isOn ? LocalizedStringKey("Captura activa. Prem per pausar") : LocalizedStringKey("Captura en pausa. Prem per reprendre"))
    }
}

private struct KeyHint: View {
    let key: String
    let label: LocalizedStringKey

    var body: some View {
        HStack(spacing: 5) {
            Text(key)
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .padding(.horizontal, 5)
                .frame(minWidth: 20, minHeight: 17)
                .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color.primary.opacity(0.08)))
            Text(label)
        }
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
    }
}

private struct EmptyStateView: View {
    let symbol: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var actionTitle: LocalizedStringKey? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(.tertiary)
                .padding(.bottom, 4)
            Text(title)
                .font(.system(size: 14, weight: .semibold))
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.link)
                    .padding(.top, 2)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
