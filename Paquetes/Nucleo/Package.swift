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
        // Recursos: listas de dominios, sufijos públicos, catálogo, nombres de apps, fuentes y el
        // informe de ejemplo. Se copian tal cual; sus licencias están en LICENCIAS-DATOS.md.
        .target(name: "Nucleo", resources: [.copy("Recursos")]),
        .testTarget(name: "NucleoTests", dependencies: ["Nucleo"], resources: [.copy("Fixtures")])
    ]
)
