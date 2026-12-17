import Carbon.HIToolbox

/// Dreceres globals amb l'API Carbon `RegisterEventHotKey`.
/// Avantatge clau: NO requereix permís d'Accessibilitat ni de Monitorització d'entrada
/// (a diferència de `NSEvent.addGlobalMonitorForEvents` o un CGEventTap).
final class HotKeyManager {

    private var handlerRef: EventHandlerRef?
    private var registered: [UInt32: (ref: EventHotKeyRef, action: ShortcutAction)] = [:]
    private let onHotKey: (ShortcutAction) -> Void
    private static let signature = OSType(0x434C_4950) // 'CLIP'

    init(onHotKey: @escaping (ShortcutAction) -> Void) {
        self.onHotKey = onHotKey
        installHandler()
    }

    /// Torna a registrar totes les dreceres. Retorna les accions que no s'han pogut registrar
    /// (normalment perquè una altra app ja fa servir aquella combinació).
    @discardableResult
    func register(_ combos: [ShortcutAction: KeyCombo]) -> [ShortcutAction] {
        unregisterAll()
        var failed: [ShortcutAction] = []
        for (index, action) in ShortcutAction.allCases.enumerated() where action.isGlobal {
            guard let combo = combos[action] else { continue }
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: Self.signature, id: UInt32(index + 1))
            let status = RegisterEventHotKey(UInt32(combo.keyCode), combo.carbonModifiers, id,
                                             GetApplicationEventTarget(), 0, &ref)
            if status == noErr, let ref {
                registered[id.id] = (ref, action)
            } else {
                failed.append(action)
            }
        }
        return failed
    }

    func unregisterAll() {
        for entry in registered.values { UnregisterEventHotKey(entry.ref) }
        registered.removeAll()
    }

    private func installHandler() {
        var eventSpec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))
        let context = Unmanaged.passUnretained(self).toOpaque()
        // El callback C no pot capturar context: passem `self` via userData.
        InstallEventHandler(GetApplicationEventTarget(), { _, event, userData in
            guard let event, let userData else { return noErr }
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                           EventParamType(typeEventHotKeyID), nil,
                                           MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
            guard status == noErr else { return noErr }
            let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
            if let action = manager.registered[hotKeyID.id]?.action {
                DispatchQueue.main.async { manager.onHotKey(action) }
            }
            return noErr
        }, 1, &eventSpec, context, &handlerRef)
    }

    deinit {
        unregisterAll()
        if let handlerRef { RemoveEventHandler(handlerRef) }
    }
}
