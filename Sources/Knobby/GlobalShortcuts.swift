import Carbon.HIToolbox

/// Keyboard shortcuts that work while any app is in front.
/// Uses Carbon's hot keys, because the newer way to watch the keyboard needs the Accessibility permission.
@MainActor
final class GlobalShortcuts {
    enum Shortcut: UInt32, CaseIterable {
        case volumeUp = 1, volumeDown, mute

        var keyCode: Int {
            switch self {
            case .volumeUp: kVK_UpArrow
            case .volumeDown: kVK_DownArrow
            case .mute: kVK_ANSI_M
            }
        }

        /// Holding mute must not flick the sound on and off.
        var repeats: Bool { self != .mute }
    }

    /// Control-Option alone would clash with VoiceOver and window managers.
    private static let modifiers = UInt32(controlKey | optionKey | cmdKey)
    /// Marks the hot keys as Knobby's: "KNOB" as four letters in one number.
    private static let signature: OSType = 0x4B4E_4F42

    private let onPress: (Shortcut) -> Void
    private var hotKeys: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?
    private var held: Shortcut?
    private var repeatTask: Task<Void, Never>?

    init(onPress: @escaping (Shortcut) -> Void) {
        self.onPress = onPress
    }

    func start() {
        guard handler == nil else { return }
        let kinds = [kEventHotKeyPressed, kEventHotKeyReleased]
        let events = kinds.map { EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32($0)) }
        // The handler gets a plain pointer to self, which is safe because the app keeps this object until it quits.
        InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            GetEventParameter(
                event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                nil, MemoryLayout<EventHotKeyID>.size, nil, &id
            )
            guard id.signature == GlobalShortcuts.signature, let shortcut = Shortcut(rawValue: id.id) else {
                return OSStatus(eventNotHandledErr)
            }
            let isPressed = GetEventKind(event) == UInt32(kEventHotKeyPressed)
            let shortcuts = Unmanaged<GlobalShortcuts>.fromOpaque(context).takeUnretainedValue()
            // macOS always delivers hot keys on the main thread.
            MainActor.assumeIsolated {
                if isPressed { shortcuts.press(shortcut) } else { shortcuts.release(shortcut) }
            }
            return noErr
        }, events.count, events, Unmanaged.passUnretained(self).toOpaque(), &handler)

        for shortcut in Shortcut.allCases {
            var hotKey: EventHotKeyRef?
            let id = EventHotKeyID(signature: Self.signature, id: shortcut.rawValue)
            RegisterEventHotKey(UInt32(shortcut.keyCode), Self.modifiers, id, GetApplicationEventTarget(), 0, &hotKey)
            // Nil if macOS refuses the keys. The other shortcuts still work.
            if let hotKey { hotKeys.append(hotKey) }
        }
    }

    func stop() {
        endHold()
        hotKeys.forEach { UnregisterEventHotKey($0) }
        hotKeys = []
        if let handler { RemoveEventHandler(handler) }
        handler = nil
    }

    /// Hot keys don't repeat by themselves, so holding one is timed here.
    func press(_ shortcut: Shortcut) {
        endHold()
        held = shortcut
        onPress(shortcut)
        guard shortcut.repeats else { return }
        repeatTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            while !Task.isCancelled {
                self?.onPress(shortcut)
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }

    /// Ignores a key that another one has already replaced.
    func release(_ shortcut: Shortcut) {
        if shortcut == held { endHold() }
    }

    private func endHold() {
        held = nil
        repeatTask?.cancel()
        repeatTask = nil
    }
}
