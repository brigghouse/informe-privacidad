import Foundation

/// Un informe de 60.000 líneas y 140 apps, unos 14 MB, con el formato que documenta Apple.
/// Se genera al probar para no guardarlo en el repositorio. Determinista: siempre es el mismo.
enum InformeGrande {
    static let lineas = 60_000
    static let apps = 140

    static func escribir(en url: URL) throws {
        let categorias = ["camera", "contacts", "location", "mediaLibrary", "microphone", "photos", "screenRecording"]
        let dominios = ["api.ejemplo.com", "cdn.ejemplo.net", "medicion.example.com", "app-measurement.com",
                        "googleads.g.doubleclick.net", "graph.facebook.com", "tiles.example.net"]
        var semilla: UInt64 = 2_026
        func azar(_ tope: Int) -> Int {
            semilla = semilla &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int(semilla >> 33) % tope
        }
        func dos(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        var texto = ""
        texto.reserveCapacity(15_000_000)
        for numero in 0..<(lineas / 3) {
            let app = "com.ejemplo.app\(azar(apps))"
            let dia = 19 + azar(7), hora = azar(24), minuto = azar(50), segundo = dos(azar(60))
            let sello = "2026-12-\(dia)T\(dos(hora)):"
            let id = "8A4054BB-1810-4F8B-8163-\(100_000_000_000 + numero)"
            let accesor = #"{"accessor":{"identifier":"\#(app)","identifierType":"bundleID"},"category":"\#(categorias[azar(7)])","identifier":"\#(id)","kind":"#
            texto += accesor + #""intervalBegin","timeStamp":"\#(sello)\#(dos(minuto)):\#(segundo).532+01:00","type":"access"}"# + "\n"
            texto += accesor + #""intervalEnd","timeStamp":"\#(sello)\#(dos(minuto + azar(10))):59.990+01:00","type":"access"}"# + "\n"
            let dominio = azar(3) == 0 ? "h\(azar(900)).servicio\(azar(300)).com" : dominios[azar(7)]
            texto += #"{"domain":"\#(dominio)","firstTimeStamp":"\#(sello)00:00Z","context":"","timeStamp":"\#(sello)\#(dos(minuto)):\#(segundo)Z","domainType":\#(1 + azar(2)),"initiatedType":"\#(azar(4) == 0 ? "NonAppInitiated" : "AppInitiated")","hits":\#(1 + azar(200)),"type":"networkActivity","domainOwner":"","bundleID":"\#(app)"}"# + "\n"
        }
        try Data(texto.utf8).write(to: url)
    }
}
