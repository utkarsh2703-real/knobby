import CoreAudio

/// A Core Audio call that failed, with the code macOS returned.
struct AudioError: Error {
    let status: OSStatus

    static func check(_ status: OSStatus) throws {
        guard status == noErr else { throw AudioError(status: status) }
    }
}

/// Typed access to Core Audio properties, which are otherwise raw memory.
extension AudioObjectID {
    static let system = AudioObjectID(kAudioObjectSystemObject)

    private static func address(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: scope,
            mElement: kAudioObjectPropertyElementMain
        )
    }

    func number(_ selector: AudioObjectPropertySelector) throws -> UInt32 {
        var address = Self.address(selector)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        try AudioError.check(AudioObjectGetPropertyData(self, &address, 0, nil, &size, &value))
        return value
    }

    /// Samples per second, or nil if this is not a device.
    var sampleRate: Double? {
        var address = Self.address(kAudioDevicePropertyNominalSampleRate)
        var value = 0.0
        var size = UInt32(MemoryLayout<Double>.size)
        let status = AudioObjectGetPropertyData(self, &address, 0, nil, &size, &value)
        return status == noErr && value.isFinite && value > 0 ? value : nil
    }

    /// A setting of an output device, or nil if the device does not have it.
    func outputSetting<Value: BitwiseCopyable>(_ selector: AudioObjectPropertySelector, initial: Value) -> Value? {
        var address = Self.address(selector, scope: kAudioObjectPropertyScopeOutput)
        var value = initial
        var size = UInt32(MemoryLayout<Value>.size)
        let status = AudioObjectGetPropertyData(self, &address, 0, nil, &size, &value)
        return status == noErr ? value : nil
    }

    func setOutputSetting<Value: BitwiseCopyable>(_ selector: AudioObjectPropertySelector, to value: Value) {
        var address = Self.address(selector, scope: kAudioObjectPropertyScopeOutput)
        var value = value
        AudioObjectSetPropertyData(self, &address, 0, nil, UInt32(MemoryLayout<Value>.size), &value)
    }

    func string(_ selector: AudioObjectPropertySelector) throws -> String {
        var address = Self.address(selector)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        try AudioError.check(AudioObjectGetPropertyData(self, &address, 0, nil, &size, &value))
        return value.map { $0.takeRetainedValue() as String } ?? ""
    }

    func objects(_ selector: AudioObjectPropertySelector) throws -> [AudioObjectID] {
        var address = Self.address(selector)
        var size: UInt32 = 0
        try AudioError.check(AudioObjectGetPropertyDataSize(self, &address, 0, nil, &size))
        var values = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        try AudioError.check(AudioObjectGetPropertyData(self, &address, 0, nil, &size, &values))
        // The list can shrink between the two calls.
        return Array(values.prefix(Int(size) / MemoryLayout<AudioObjectID>.size))
    }

    /// Calls `handler` on the main queue whenever the property changes, until the result is released.
    func observe(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal,
        handler: @escaping @MainActor () -> Void
    ) -> PropertyObservation {
        PropertyObservation(object: self, address: Self.address(selector, scope: scope), handler: handler)
    }
}

/// Keeps a property listener alive. Releasing it removes the listener.
final class PropertyObservation {
    private let object: AudioObjectID
    private var address: AudioObjectPropertyAddress
    private let block: AudioObjectPropertyListenerBlock

    fileprivate init(
        object: AudioObjectID,
        address: AudioObjectPropertyAddress,
        handler: @escaping @MainActor () -> Void
    ) {
        self.object = object
        self.address = address
        block = { _, _ in MainActor.assumeIsolated { handler() } }
        AudioObjectAddPropertyListenerBlock(object, &self.address, .main, block)
    }

    deinit {
        AudioObjectRemovePropertyListenerBlock(object, &address, .main, block)
    }
}
