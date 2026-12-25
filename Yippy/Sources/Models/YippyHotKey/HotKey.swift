import AppKit
import Carbon

public enum Key: Hashable, CustomStringConvertible {
    case a
    case v
    case `return`
    case escape
    case downArrow
    case upArrow
    case pageDown
    case pageUp
    case command
    case option
    case control
    case shift

    public init?(carbonKeyCode: UInt32) {
        switch carbonKeyCode {
        case UInt32(kVK_ANSI_A): self = .a
        case UInt32(kVK_ANSI_V): self = .v
        case UInt32(kVK_Return): self = .`return`
        case UInt32(kVK_Escape): self = .escape
        case UInt32(kVK_DownArrow): self = .downArrow
        case UInt32(kVK_UpArrow): self = .upArrow
        case UInt32(kVK_PageDown): self = .pageDown
        case UInt32(kVK_PageUp): self = .pageUp
        case UInt32(kVK_Command): self = .command
        case UInt32(kVK_Option): self = .option
        case UInt32(kVK_Control): self = .control
        case UInt32(kVK_Shift): self = .shift
        default: return nil
        }
    }

    public var carbonKeyCode: UInt32 {
        switch self {
        case .a: return UInt32(kVK_ANSI_A)
        case .v: return UInt32(kVK_ANSI_V)
        case .`return`: return UInt32(kVK_Return)
        case .escape: return UInt32(kVK_Escape)
        case .downArrow: return UInt32(kVK_DownArrow)
        case .upArrow: return UInt32(kVK_UpArrow)
        case .pageDown: return UInt32(kVK_PageDown)
        case .pageUp: return UInt32(kVK_PageUp)
        case .command: return UInt32(kVK_Command)
        case .option: return UInt32(kVK_Option)
        case .control: return UInt32(kVK_Control)
        case .shift: return UInt32(kVK_Shift)
        }
    }

    public var description: String {
        switch self {
        case .a: return "A"
        case .v: return "V"
        case .`return`: return "↩︎"
        case .escape: return "⎋"
        case .downArrow: return "↓"
        case .upArrow: return "↑"
        case .pageDown: return "⇟"
        case .pageUp: return "⇞"
        case .command: return "⌘"
        case .option: return "⌥"
        case .control: return "⌃"
        case .shift: return "⇧"
        }
    }
}

extension NSEvent.ModifierFlags {
    public var carbonFlags: UInt32 {
        var carbonFlags: UInt32 = 0
        if contains(.command) { carbonFlags |= UInt32(cmdKey) }
        if contains(.option) { carbonFlags |= UInt32(optionKey) }
        if contains(.control) { carbonFlags |= UInt32(controlKey) }
        if contains(.shift) { carbonFlags |= UInt32(shiftKey) }
        return carbonFlags
    }

    public init(carbonFlags: UInt32) {
        self.init()
        if carbonFlags & UInt32(cmdKey) == UInt32(cmdKey) { insert(.command) }
        if carbonFlags & UInt32(optionKey) == UInt32(optionKey) { insert(.option) }
        if carbonFlags & UInt32(controlKey) == UInt32(controlKey) { insert(.control) }
        if carbonFlags & UInt32(shiftKey) == UInt32(shiftKey) { insert(.shift) }
    }
}

extension NSEvent.ModifierFlags: CustomStringConvertible {
    public var description: String {
        var output = ""
        if contains(.control) { output += Key.control.description }
        if contains(.option) { output += Key.option.description }
        if contains(.shift) { output += Key.shift.description }
        if contains(.command) { output += Key.command.description }
        return output
    }
}

public struct KeyCombo: Equatable, Codable, CustomStringConvertible {
    public var carbonKeyCode: UInt32
    public var carbonModifiers: UInt32

    public var key: Key? {
        get { Key(carbonKeyCode: carbonKeyCode) }
        set { carbonKeyCode = newValue?.carbonKeyCode ?? 0 }
    }

    public var modifiers: NSEvent.ModifierFlags {
        get { NSEvent.ModifierFlags(carbonFlags: carbonModifiers) }
        set { carbonModifiers = newValue.carbonFlags }
    }

    public init(carbonKeyCode: UInt32, carbonModifiers: UInt32 = 0) {
        self.carbonKeyCode = carbonKeyCode
        self.carbonModifiers = carbonModifiers
    }

    public init(key: Key, modifiers: NSEvent.ModifierFlags = []) {
        self.carbonKeyCode = key.carbonKeyCode
        self.carbonModifiers = modifiers.carbonFlags
    }

    public var description: String {
        return modifiers.description + (key?.description ?? "")
    }
}

public final class HotKey {
    public typealias Handler = () -> Void

    let identifier = UUID()
    public let keyCombo: KeyCombo
    public var keyDownHandler: Handler?
    public var keyUpHandler: Handler?
    public var isPaused = false {
        didSet {
            if isPaused {
                HotKeysController.unregister(self)
            } else {
                HotKeysController.register(self)
            }
        }
    }

    public init(keyCombo: KeyCombo, keyDownHandler: Handler? = nil, keyUpHandler: Handler? = nil) {
        self.keyCombo = keyCombo
        self.keyDownHandler = keyDownHandler
        self.keyUpHandler = keyUpHandler
        HotKeysController.register(self)
    }

    public convenience init(key: Key, modifiers: NSEvent.ModifierFlags, keyDownHandler: Handler? = nil, keyUpHandler: Handler? = nil) {
        self.init(keyCombo: KeyCombo(key: key, modifiers: modifiers), keyDownHandler: keyDownHandler, keyUpHandler: keyUpHandler)
    }

    deinit {
        HotKeysController.unregister(self)
    }
}

final class HotKeysController {
    final class HotKeyBox {
        let identifier: UUID
        weak var hotKey: HotKey?
        let carbonHotKeyID: UInt32
        var carbonEventHotKey: EventHotKeyRef?

        init(hotKey: HotKey, carbonHotKeyID: UInt32) {
            self.identifier = hotKey.identifier
            self.hotKey = hotKey
            self.carbonHotKeyID = carbonHotKeyID
        }
    }

    static var hotKeys = [UInt32: HotKeyBox]()
    private static var hotKeysCount: UInt32 = 0

    static let eventHotKeySignature: UInt32 = {
        let string = "SSHk"
        var result: FourCharCode = 0
        for char in string.utf16 {
            result = (result << 8) + FourCharCode(char)
        }
        return result
    }()

    private static let eventSpec = [
        EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
        EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased))
    ]

    private static var eventHandler: EventHandlerRef?

    static func register(_ hotKey: HotKey) {
        if hotKeys.values.contains(where: { $0.identifier == hotKey.identifier }) {
            return
        }

        hotKeysCount += 1
        let box = HotKeyBox(hotKey: hotKey, carbonHotKeyID: hotKeysCount)
        hotKeys[box.carbonHotKeyID] = box

        var eventHotKey: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: eventHotKeySignature, id: box.carbonHotKeyID)
        let registerError = RegisterEventHotKey(
            hotKey.keyCombo.carbonKeyCode,
            hotKey.keyCombo.carbonModifiers,
            hotKeyID,
            GetEventDispatcherTarget(),
            0,
            &eventHotKey
        )

        guard registerError == noErr, eventHotKey != nil else {
            hotKeys.removeValue(forKey: box.carbonHotKeyID)
            return
        }

        box.carbonEventHotKey = eventHotKey
        updateEventHandler()
    }

    static func unregister(_ hotKey: HotKey) {
        guard let box = hotKeys.values.first(where: { $0.identifier == hotKey.identifier }) else {
            return
        }
        if let ref = box.carbonEventHotKey {
            UnregisterEventHotKey(ref)
        }
        box.hotKey = nil
        hotKeys.removeValue(forKey: box.carbonHotKeyID)
    }

    static func handleCarbonEvent(_ event: EventRef?) -> OSStatus {
        guard let event = event else {
            return OSStatus(eventNotHandledErr)
        }

        var hotKeyID = EventHotKeyID()
        let error = GetEventParameter(
            event,
            UInt32(kEventParamDirectObject),
            UInt32(typeEventHotKeyID),
            nil,
            MemoryLayout<EventHotKeyID>.size,
            nil,
            &hotKeyID
        )
        if error != noErr {
            return error
        }

        guard hotKeyID.signature == eventHotKeySignature,
              let hotKey = hotKey(for: hotKeyID.id)
        else {
            return OSStatus(eventNotHandledErr)
        }

        switch GetEventKind(event) {
        case UInt32(kEventHotKeyPressed):
            if !hotKey.isPaused, let handler = hotKey.keyDownHandler {
                handler()
                return noErr
            }
        case UInt32(kEventHotKeyReleased):
            if !hotKey.isPaused, let handler = hotKey.keyUpHandler {
                handler()
                return noErr
            }
        default:
            break
        }

        return OSStatus(eventNotHandledErr)
    }

    private static func updateEventHandler() {
        if hotKeysCount == 0 || eventHandler != nil {
            return
        }
        InstallEventHandler(GetEventDispatcherTarget(), hotKeyEventHandler, 2, eventSpec, nil, &eventHandler)
    }

    private static func hotKey(for carbonHotKeyID: UInt32) -> HotKey? {
        if let hotKey = hotKeys[carbonHotKeyID]?.hotKey {
            return hotKey
        }
        hotKeys.removeValue(forKey: carbonHotKeyID)
        return nil
    }
}

private func hotKeyEventHandler(eventHandlerCall: EventHandlerCallRef?, event: EventRef?, userData: UnsafeMutableRawPointer?) -> OSStatus {
    return HotKeysController.handleCarbonEvent(event)
}
