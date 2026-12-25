import Foundation

public enum ErrorAlmacen: Error, Equatable, Sendable {
    case noExiste(UUID)
    case ilegible(UUID)
}

/// Guarda cada informe como un fichero JSON (`<uuid>.json`) más un `indice.json`.
///
/// Los ficheros contienen los dominios que el usuario visitó: se escriben con protección de datos
/// completa y quedan fuera de la copia de seguridad. El fichero original no se conserva.
///
/// No sincroniza llamadas concurrentes: úsalo desde un solo sitio (el almacén de la app).
public struct AlmacenFicheros: Sendable {
    public let directorio: URL
    private static let nombreIndice = "indice.json"

    public init(directorio: URL) {
        self.directorio = directorio
    }

    /// `Application Support/Informes`.
    public static func porDefecto() throws -> AlmacenFicheros {
        let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                               appropriateFor: nil, create: true)
        return AlmacenFicheros(directorio: base.appendingPathComponent("Informes", isDirectory: true))
    }

    func url(_ id: UUID) -> URL {
        directorio.appendingPathComponent(id.uuidString + ".json", isDirectory: false)
    }

    private var urlIndice: URL { directorio.appendingPathComponent(AlmacenFicheros.nombreIndice) }

    public func guardar(_ informe: Informe) throws {
        try preparar()
        try escribir(try JSONEncoder().encode(informe), en: url(informe.id))
        var indice = leerIndice() ?? []
        indice.removeAll { $0.id == informe.id }
        indice.append(informe.resumen)
        try escribirIndice(indice)
    }

    /// Los informes guardados, el más reciente primero. Nunca falla: si el índice falta, está
    /// corrupto o no cuadra con los ficheros, se reconstruye leyéndolos; un informe ilegible se
    /// omite.
    public func listar() -> [ResumenInforme] {
        let enDisco = Set(idsEnDisco())
        let guardado = leerIndice()
        if guardado == nil && enDisco.isEmpty { return [] }
        var indice = guardado ?? []
        indice.removeAll { !enDisco.contains($0.id) }
        var vistos = Set<UUID>()
        indice.removeAll { !vistos.insert($0.id).inserted }
        let faltan = enDisco.subtracting(vistos)
        for id in faltan {
            if let informe = try? cargar(id) { indice.append(informe.resumen) }
        }
        if guardado != indice { try? escribirIndice(indice) }
        return indice.sorted { ($1.importado, $0.id.uuidString) < ($0.importado, $1.id.uuidString) }
    }

    public func cargar(_ id: UUID) throws -> Informe {
        let fichero = url(id)
        guard FileManager.default.fileExists(atPath: fichero.path) else { throw ErrorAlmacen.noExiste(id) }
        do {
            return try JSONDecoder().decode(Informe.self, from: try Data(contentsOf: fichero))
        } catch {
            throw ErrorAlmacen.ilegible(id)
        }
    }

    /// Borra un informe. Borrar uno que no existe no es un error.
    public func borrar(_ id: UUID) throws {
        let fichero = url(id)
        if FileManager.default.fileExists(atPath: fichero.path) {
            try FileManager.default.removeItem(at: fichero)
        }
        if var indice = leerIndice() {
            indice.removeAll { $0.id == id }
            try escribirIndice(indice)
        }
    }

    /// Borra la carpeta entera, índice incluido.
    public func borrarTodo() throws {
        if FileManager.default.fileExists(atPath: directorio.path) {
            try FileManager.default.removeItem(at: directorio)
        }
    }

    /// `true` si el fichero del informe está marcado para quedar fuera de la copia de seguridad.
    /// Fuera de las plataformas de Apple devuelve siempre `false`.
    public func excluidoDeLaCopia(_ id: UUID) -> Bool {
        #if canImport(Darwin)
        return (try? url(id).resourceValues(forKeys: [.isExcludedFromBackupKey]))?.isExcludedFromBackup ?? false
        #else
        return false
        #endif
    }

    // MARK: Interno

    private func preparar() throws {
        try FileManager.default.createDirectory(at: directorio, withIntermediateDirectories: true)
        excluirDeLaCopia(directorio)
    }

    private func escribir(_ datos: Data, en destino: URL) throws {
        #if canImport(Darwin)
        try datos.write(to: destino, options: [.atomic, .completeFileProtection])
        #else
        try datos.write(to: destino, options: [.atomic])
        #endif
        excluirDeLaCopia(destino)
    }

    private func excluirDeLaCopia(_ url: URL) {
        #if canImport(Darwin)
        var copia = url
        var valores = URLResourceValues()
        valores.isExcludedFromBackup = true
        try? copia.setResourceValues(valores)
        #endif
    }

    private func leerIndice() -> [ResumenInforme]? {
        guard let datos = try? Data(contentsOf: urlIndice) else { return nil }
        return try? JSONDecoder().decode([ResumenInforme].self, from: datos)
    }

    private func escribirIndice(_ indice: [ResumenInforme]) throws {
        try preparar()
        try escribir(try JSONEncoder().encode(indice), en: urlIndice)
    }

    private func idsEnDisco() -> [UUID] {
        let nombres = (try? FileManager.default.contentsOfDirectory(atPath: directorio.path)) ?? []
        return nombres.compactMap { nombre in
            nombre.hasSuffix(".json") ? UUID(uuidString: String(nombre.dropLast(5))) : nil
        }
    }
}
