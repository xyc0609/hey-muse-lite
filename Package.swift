// swift-tools-version: 5.9
import PackageDescription
import Foundation
let vendor = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Vendor/static").path

let libraries = ["sherpa-onnx-c-api", "sherpa-onnx-core", "kaldi-decoder-core", "kaldi-hmm-gmm-core", "kaldi-native-fbank-core", "kaldi-native-io-core", "kissfft-float", "sherpa-onnx-kaldifst-core", "sherpa-onnx-fstfar", "sherpa-onnx-fst", "ssentencepiece_core", "utf8proc", "onnxruntime"]
let staticLink = libraries.map { vendor + "/lib" + $0 + ".a" } + ["-lc++", "-Xlinker", "-dead_strip"]

let package = Package(
    name: "HeyMuseLite",
    platforms: [.macOS("15.0")],
    products: [
        .executable(name: "HeyMuseLite", targets: ["HeyMuseLite"]),
        .executable(name: "HeyMuseChecks", targets: ["HeyMuseChecks"]),
         .executable(name: "HeyMuseWakeChecks", targets: ["HeyMuseWakeChecks"])
    ],
    dependencies: [],
    targets: [
        .target(name: "HeyMuseCore"),
        .target(name: "WakeBridge", linkerSettings: [.unsafeFlags(staticLink), .linkedFramework("CoreML"), .linkedFramework("Accelerate")]),
        .target(name: "HeyMuseWake", dependencies: ["WakeBridge"], swiftSettings: [.unsafeFlags(["-no-toolchain-stdlib-rpath"])]),
        .executableTarget(name: "HeyMuseLite", dependencies: ["HeyMuseCore", "HeyMuseWake"], swiftSettings: [.unsafeFlags(["-no-toolchain-stdlib-rpath"])]),
        .executableTarget(name: "HeyMuseChecks", dependencies: ["HeyMuseCore"], path: "Tests/HeyMuseChecks"),
        .executableTarget(name: "HeyMuseWakeChecks", dependencies: ["HeyMuseWake", "WakeBridge"], path: "Tests/HeyMuseWakeChecks", swiftSettings: [.unsafeFlags(["-no-toolchain-stdlib-rpath"])])
    ],
    swiftLanguageVersions: [.v5]
)
