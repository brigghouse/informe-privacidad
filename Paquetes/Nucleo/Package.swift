// swift-tools-version: 6.0
import PackageDescription

// Lógica de Reguero: lectura del informe, sesiones, clasificación, análisis, exportación
// y persistencia. Solo Foundation: sin UIKit, sin SwiftUI y sin red.
let package = Package(
    name: "Nucleo",
    defaultLocalization: "es",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Nucleo", targets: ["Nucleo"])
    ],
    targets: [
        .target(name: "Nucleo"),
        .testTarget(name: "NucleoTests", dependencies: ["Nucleo"])
    ]
)
