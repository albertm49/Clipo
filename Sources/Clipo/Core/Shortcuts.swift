import AppKit
import Carbon.HIToolbox
import Observation

/// Una combinació de tecles: codi físic de la tecla + modificadors.
struct KeyCombo: Codable, Hashable {
    var keyCode: UInt16
    var modifiers: UInt
    /// Nom de la tecla per mostrar-lo (p. ex. "V", "↩").
    var key: String

    static let relevantFlags: NSEvent.ModifierFlags = [.command, .option, .control, .shift]

    init(keyCode: Int, modifiers: NSEvent.ModifierFlags, key: String) {
        self.keyCode = UInt16(keyCode)
        self.modifiers = modifiers.intersection(Self.relevantFlags).rawValue
        self.key = key
    }

    init?(event: NSEvent) {
        let name = Self.specialKeyNames[Int(event.keyCode)]
            ?? event.charactersIgnoringModifiers?.uppercased()
        guard let name, !name.trimmingCharacters(in: .whitespaces).isEmpty || event.keyCode == UInt16(kVK_Space)
        else { return nil }
        self.init(keyCode: Int(event.keyCode), modifiers: event.modifierFlags, key: name)
    }

    var flags: NSEvent.ModifierFlags { NSEvent.ModifierFlags(rawValue: modifiers) }

    func matches(_ event: NSEvent) -> Bool {
        event.keyCode == keyCode && event.modifierFlags.intersection(Self.relevantFlags) == flags
    }

    /// Com es mostra: ⌃⌥⇧⌘ + tecla (l'ordre estàndard de macOS).
    var display: String {
        var s = ""
        if flags.contains(.control) { s += "⌃" }
        if flags.contains(.option) { s += "⌥" }
        if flags.contains(.shift) { s += "⇧" }
        if flags.contains(.command) { s += "⌘" }
        let name = Int(keyCode) == kVK_Space ? String(localized: "Espai") : key
        return s + name
    }

    var carbonModifiers: UInt32 {
        var m = 0
        if flags.contains(.command) { m |= cmdKey }
        if flags.contains(.option) { m |= optionKey }
        if flags.contains(.control) { m |= controlKey }
        if flags.contains(.shift) { m |= shiftKey }
        return UInt32(m)
    }

    var hasCommandLikeModifier: Bool {
        !flags.intersection([.command, .control, .option]).isEmpty
    }

    static let specialKeyNames: [Int: String] = [
        kVK_Return: "↩", kVK_ANSI_KeypadEnter: "⌅", kVK_Tab: "⇥", kVK_Space: "Espai",
        kVK_Delete: "⌫", kVK_ForwardDelete: "⌦", kVK_Escape: "esc",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_DownArrow: "↓", kVK_UpArrow: "↑",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
        kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
    ]

    private static let functionKeys: Set<Int> = [
        kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10, kVK_F11, kVK_F12,
    ]

    /// Tecles que el panell fa servir sempre (navegar, tancar, ⌘1…⌘9): no es poden reassignar.
    var isReservedInPanel: Bool {
        let code = Int(keyCode)
        if [kVK_UpArrow, kVK_DownArrow, kVK_Escape, kVK_ANSI_KeypadEnter].contains(code) { return true }
        if flags == .command {
            let digits = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
                          kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9, kVK_ANSI_W]
            if digits.contains(code) { return true }
        }
        return false
    }

    /// Una drecera del panell sense ⌘/⌥/⌃ només pot ser ↩, ⇥ o una tecla de funció:
    /// qualsevol altra (lletres, ⌫, espai…) impediria escriure al cercador.
    var isUsableInPanel: Bool {
        if hasCommandLikeModifier { return true }
        let code = Int(keyCode)
        return code == kVK_Return || code == kVK_Tab || Self.functionKeys.contains(code)
    }

    /// Una drecera global necessita ⌘, ⌥ o ⌃ (o ser una tecla de funció).
    var isUsableGlobally: Bool {
        hasCommandLikeModifier || Self.functionKeys.contains(Int(keyCode))
    }
}

/// Totes les accions amb drecera configurable.
enum ShortcutAction: String, CaseIterable, Identifiable {
    // Globals (funcionen des de qualsevol app)
    case openPanel, stopQueue
    // Dins del panell
    case paste, queue, preview, edit, copyText, pin, save, selectAll, delete

    var id: String { rawValue }

    var isGlobal: Bool { self == .openPanel || self == .stopQueue }

    var title: String {
        switch self {
        case .openPanel: String(localized: "Obre / tanca Clipo")
        case .stopQueue: String(localized: "Atura la cua d'enganxar")
        case .paste: String(localized: "Enganxa (o copia) l'element")
        case .queue: String(localized: "Envia la selecció a la cua")
        case .preview: String(localized: "Vista prèvia")
        case .edit: String(localized: "Edita el text")
        case .copyText: String(localized: "Copia el text d'una imatge")
        case .pin: String(localized: "Fixa / desfixa")
        case .save: String(localized: "Desa les imatges a Descàrregues")
        case .selectAll: String(localized: "Selecciona-ho tot")
        case .delete: String(localized: "Esborra l'element")
        }
    }

    var defaultCombo: KeyCombo? {
        switch self {
        case .openPanel: KeyCombo(keyCode: kVK_ANSI_V, modifiers: [.command, .shift], key: "V")
        case .stopQueue: nil
        case .paste: KeyCombo(keyCode: kVK_Return, modifiers: [], key: "↩")
        case .queue: KeyCombo(keyCode: kVK_Return, modifiers: [.option], key: "↩")
        case .preview: KeyCombo(keyCode: kVK_Tab, modifiers: [], key: "⇥")
        case .edit: KeyCombo(keyCode: kVK_ANSI_E, modifiers: [.command], key: "E")
        case .copyText: KeyCombo(keyCode: kVK_ANSI_T, modifiers: [.command], key: "T")
        case .pin: KeyCombo(keyCode: kVK_ANSI_P, modifiers: [.command], key: "P")
        case .save: KeyCombo(keyCode: kVK_ANSI_S, modifiers: [.command], key: "S")
        case .selectAll: KeyCombo(keyCode: kVK_ANSI_A, modifiers: [.command], key: "A")
        case .delete: KeyCombo(keyCode: kVK_Delete, modifiers: [.command], key: "⌫")
        }
    }
}

/// Dreceres actuals (per defecte o personalitzades), desades a UserDefaults.
@MainActor
@Observable
final class ShortcutStore {
    static let shared = ShortcutStore()

    private(set) var combos: [ShortcutAction: KeyCombo] = [:]
    /// Es crida quan canvien (per tornar a registrar les dreceres globals).
    @ObservationIgnored var onChange: (() -> Void)?

    private static func defaultsKey(_ action: ShortcutAction) -> String { "shortcut.\(action.rawValue)" }
    private static let noneMarker = Data("none".utf8)

    private init() { load() }

    func combo(for action: ShortcutAction) -> KeyCombo? { combos[action] }

    func display(_ action: ShortcutAction) -> String? { combos[action]?.display }

    func action(matching event: NSEvent, global: Bool) -> ShortcutAction? {
        ShortcutAction.allCases.first { $0.isGlobal == global && combos[$0]?.matches(event) == true }
    }

    /// Assigna (o treu, amb nil) una drecera. Si una altra acció ja la feia servir, se li treu
    /// i es retorna quina era, per avisar-ne.
    @discardableResult
    func set(_ combo: KeyCombo?, for action: ShortcutAction) -> ShortcutAction? {
        var displaced: ShortcutAction?
        if let combo {
            for other in ShortcutAction.allCases where other != action && combos[other] == combo {
                combos[other] = nil
                save(other)
                displaced = other
            }
        }
        combos[action] = combo
        save(action)
        onChange?()
        return displaced
    }

    func resetAll() {
        for action in ShortcutAction.allCases {
            UserDefaults.standard.removeObject(forKey: Self.defaultsKey(action))
        }
        load()
        onChange?()
    }

    var isAllDefault: Bool {
        ShortcutAction.allCases.allSatisfy { combos[$0] == $0.defaultCombo }
    }

    private func load() {
        var result: [ShortcutAction: KeyCombo] = [:]
        for action in ShortcutAction.allCases {
            let data = UserDefaults.standard.data(forKey: Self.defaultsKey(action))
            if data == Self.noneMarker { continue }
            if let data, let combo = try? JSONDecoder().decode(KeyCombo.self, from: data) {
                result[action] = combo
            } else if let def = action.defaultCombo {
                result[action] = def
            }
        }
        combos = result
    }

    private func save(_ action: ShortcutAction) {
        let key = Self.defaultsKey(action)
        if let combo = combos[action] {
            if combo == action.defaultCombo { UserDefaults.standard.removeObject(forKey: key) }
            else { UserDefaults.standard.set(try? JSONEncoder().encode(combo), forKey: key) }
        } else {
            UserDefaults.standard.set(Self.noneMarker, forKey: key)
        }
    }
}
