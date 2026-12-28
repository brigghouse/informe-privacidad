import Foundation
import XCTest
@testable import Nucleo

enum Apoyo {
    static func fixture(_ nombre: String) throws -> URL {
        let partes = nombre.split(separator: ".")
        let url = Bundle.module.url(forResource: String(partes[0]), withExtension: String(partes[1]),
                                    subdirectory: "Fixtures")
        return try XCTUnwrap(url, "falta el fixture \(nombre)")
    }

    static func datos(_ nombre: String) throws -> Data { try Data(contentsOf: fixture(nombre)) }

    static func fecha(_ iso: String) -> Date { FechaISO.interpretar(iso)! }

    /// Calendario gregoriano en una zona dada (por defecto UTC+1, la del ejemplo).
    static func calendario(_ zona: String? = nil) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zona.flatMap(TimeZone.init(identifier:)) ?? TimeZone(secondsFromGMT: 3600)!
        return c
    }

    static func temporal(_ nombre: String = UUID().uuidString) -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("reguero-pruebas-" + nombre)
    }

    /// Clasificador pequeño y fijo, para pruebas que no dependen del catálogo real.
    static let clasificador = Clasificador(
        catalogo: [
            EntradaCatalogo(sufijo: "rastreador.test", empresa: "Rastreador", servicio: "Rastreador",
                            categoria: .atribucion, fuente: "https://example.com", revisado: "2026-12-25"),
            EntradaCatalogo(sufijo: "medidor.ejemplo.co.uk", empresa: "Ejemplo", servicio: "Medidor",
                            categoria: .analitica, fuente: "https://example.com", revisado: "2026-12-25"),
            EntradaCatalogo(sufijo: "anuncios.test", empresa: "Anuncios", servicio: "Anuncios",
                            categoria: .publicidad, fuente: "https://example.com", revisado: "2026-12-25"),
            EntradaCatalogo(sufijo: "analitica.test", empresa: "Acme", servicio: "Acme Analytics",
                            categoria: .analitica, fuente: "https://example.com", revisado: "2026-12-25"),
            EntradaCatalogo(sufijo: "nube.test", empresa: "Nube", servicio: "Nube CDN",
                            categoria: .infraestructura, fuente: "https://example.com", revisado: "2026-12-25")
        ],
        sufijos: SufijosPublicos(texto: "// ===BEGIN ICANN DOMAINS===\ncom\ntest\nuk\nco.uk\n*.ck\n!www.ck\n// ===END ICANN DOMAINS===\n// ===BEGIN PRIVATE DOMAINS===\nprivado.com\n"))

    static let nombres = NombresApps(conocidas: [:])

    static func acceso(_ app: String, _ categoria: Categoria, _ id: String, _ clase: ClaseAcceso,
                       _ iso: String) -> RegistroAcceso {
        RegistroAcceso(app: app, categoria: categoria, idIntervalo: id, clase: clase, fecha: fecha(iso))
    }

    /// Una sesión completa: dos registros.
    static func sesion(_ app: String, _ categoria: Categoria, _ inicio: String, _ fin: String,
                       id: String = UUID().uuidString) -> [RegistroAcceso] {
        [acceso(app, categoria, id, .inicio, inicio), acceso(app, categoria, id, .fin, fin)]
    }

    static func red(_ app: String, _ dominio: String, veces: Int = 1, apple: Bool = false,
                    contexto: String = "") -> RegistroRed {
        RegistroRed(app: app, dominio: dominio, contexto: contexto,
                    primera: fecha("2026-11-02T10:00:00Z"), ultima: fecha("2026-11-03T10:00:00Z"),
                    veces: veces, iniciadaPor: contexto.isEmpty ? .app : .usuario,
                    tipoApple: apple ? 1 : 2)
    }

    static func analisis(accesos: [RegistroAcceso] = [], red: [RegistroRed] = [],
                         calendario: Calendar = Apoyo.calendario()) -> Analisis {
        let informe = Informe(lectura: ResultadoLectura(accesos: accesos, red: red),
                              nombreFichero: "prueba.ndjson", esEjemplo: false,
                              importado: fecha("2026-11-09T09:00:00Z"), versionListas: "prueba")
        return Analizador.analizar(informe, clasificador: clasificador, nombres: nombres,
                                   calendario: calendario)
    }

    /// Memoria del proceso, en bytes. En Linux, la residente actual; en Apple, el máximo
    /// alcanzado (lo que da `getrusage` sin tocar variables globales de Mach).
    static func memoriaResidente() -> Int {
        #if os(Linux)
        guard let texto = try? String(contentsOfFile: "/proc/self/statm", encoding: .utf8) else { return 0 }
        let campos = texto.split(separator: " ")
        return campos.count > 1 ? (Int(campos[1]) ?? 0) * 4096 : 0
        #else
        var uso = rusage()
        return getrusage(RUSAGE_SELF, &uso) == 0 ? Int(uso.ru_maxrss) : 0
        #endif
    }
}
