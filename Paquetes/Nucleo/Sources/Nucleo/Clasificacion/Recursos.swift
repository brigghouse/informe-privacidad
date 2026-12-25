import Foundation

/// Un recurso del paquete falta o no se puede leer. No debería pasar en una app bien empaquetada.
public enum ErrorRecursos: Error, Equatable, Sendable {
    case falta(String)
    case ilegible(String)
}

enum Recursos {
    static func url(_ nombre: String, _ tipo: String) -> URL? {
        Bundle.module.url(forResource: nombre, withExtension: tipo, subdirectory: "Recursos")
            ?? Bundle.module.url(forResource: nombre, withExtension: tipo)
    }

    static func datos(_ nombre: String, _ tipo: String) throws -> Data {
        guard let url = url(nombre, tipo) else { throw ErrorRecursos.falta("\(nombre).\(tipo)") }
        do {
            return try Data(contentsOf: url)
        } catch {
            throw ErrorRecursos.ilegible("\(nombre).\(tipo)")
        }
    }

    static func texto(_ nombre: String, _ tipo: String) throws -> String {
        String(decoding: try datos(nombre, tipo), as: UTF8.self)
    }

    static func json<T: Decodable>(_ tipoDato: T.Type, _ nombre: String) throws -> T {
        do {
            return try JSONDecoder().decode(tipoDato, from: try datos(nombre, "json"))
        } catch let error as ErrorRecursos {
            throw error
        } catch {
            throw ErrorRecursos.ilegible("\(nombre).json")
        }
    }
}

/// De dónde sale cada dato que la app muestra, con su licencia. Para «Fuentes y licencias».
public struct FuenteDatos: Sendable, Codable, Identifiable, Hashable {
    /// `apple`, `easyprivacy`, `easylist`, `psl` o `catalogo`.
    public var id: String
    public var nombre: String
    public var url: String
    public var licencia: String
    public var urlLicencia: String
    /// Texto de atribución que hay que mostrar junto a la fuente.
    public var atribucion: String
    /// Fecha en que se tomó la fuente (AAAA-MM-DD); vacía si no aplica.
    public var fecha: String
    /// SHA-256 del fichero original descargado.
    public var sha256: String?
    public var entradas: Int
}

/// Las fuentes de datos empaquetadas (`Recursos/FUENTES.json`).
public enum Fuentes {
    private struct Fichero: Codable {
        var versionListas: String
        var fuentes: [FuenteDatos]
    }

    private static let fichero: Fichero? = try? Recursos.json(Fichero.self, "FUENTES")

    /// Fecha en que se generaron las listas de dominios, «AAAA-MM-DD».
    public static var versionListas: String { fichero?.versionListas ?? "" }

    public static func todas() -> [FuenteDatos] { fichero?.fuentes ?? [] }

    public static func fuente(_ id: String) -> FuenteDatos? { todas().first { $0.id == id } }
}
