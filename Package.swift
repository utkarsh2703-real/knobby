// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Knobby",
    platforms: [.macOS(.v15)],
    targets: [
        // Volume rules. No macOS audio or UI, so it can be fully unit tested.
        .target(name: "KnobbyCore"),
        // Everything that talks to Core Audio.
        .target(name: "KnobbyAudio", dependencies: ["KnobbyCore"]),
        // The menu bar app.
        .executableTarget(name: "Knobby", dependencies: ["KnobbyCore", "KnobbyAudio"]),
        .testTarget(name: "KnobbyCoreTests", dependencies: ["KnobbyCore"]),
        .testTarget(name: "KnobbyAudioTests", dependencies: ["KnobbyAudio"]),
        .testTarget(name: "KnobbyTests", dependencies: ["Knobby", "KnobbyCore"]),
    ]
)
