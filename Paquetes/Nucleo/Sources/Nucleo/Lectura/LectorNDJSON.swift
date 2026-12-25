import Foundation

/// Por qué no se pudo importar un fichero. Cada caso tiene su pantalla de error.
public enum ErrorLectura: Error, Equatable, Sendable {
    /// No se pudo abrir o leer el fichero.
    case sinPermiso
    case demasiadoGrande(bytes: Int64, limite: Int64)
    /// El fichero no tiene ninguna línea con contenido.
    case vacio
    /// Hay líneas, pero ninguna es un registro del informe de privacidad.
    case noEsInforme
    case cancelado
}

/// Avance de una lectura, en bytes.
public struct ProgresoLectura: Sendable, Equatable {
    public let bytesLeidos: Int64
    public let bytesTotales: Int64

    public init(bytesLeidos: Int64, bytesTotales: Int64) {
        self.bytesLeidos = bytesLeidos
        self.bytesTotales = bytesTotales
    }

    /// Entre 0 y 1.
    public var fraccion: Double {
        bytesTotales > 0 ? min(1, Double(bytesLeidos) / Double(bytesTotales)) : 0
    }
}

/// Lee el fichero `.ndjson` que exporta el «Informe de privacidad de las apps» de iOS.
///
/// Va línea a línea, en bloques de 64 KB, sin cargar el fichero entero. Es tolerante: las claves
/// desconocidas se ignoran, un `type` desconocido se cuenta aparte y una línea que no es JSON no
/// detiene la lectura. Acepta BOM, finales CRLF y líneas vacías.
public struct LectorNDJSON: Sendable {
    /// 300 MB. Por encima, la lectura se rechaza con `ErrorLectura.demasiadoGrande`.
    public static let limitePorDefecto: Int64 = 300 * 1024 * 1024
    static let tamanoBloque = 64 * 1024

    public let limiteBytes: Int64

    public init(limiteBytes: Int64 = LectorNDJSON.limitePorDefecto) {
        self.limiteBytes = limiteBytes
    }

    /// Lee un fichero. Se puede cancelar cancelando la tarea que lo llama.
    /// `progreso` se llama tras cada bloque, fuera del actor principal.
    public func leer(url: URL,
                     progreso: (@Sendable (ProgresoLectura) -> Void)? = nil) async throws -> ResultadoLectura {
        try leerBloqueando(url: url, progreso: progreso, cancelado: { Task.isCancelled })
    }

    /// Lee un informe que ya está en memoria (pruebas y ficheros pequeños).
    public func leer(datos: Data) throws -> ResultadoLectura {
        guard Int64(datos.count) <= limiteBytes else {
            throw ErrorLectura.demasiadoGrande(bytes: Int64(datos.count), limite: limiteBytes)
        }
        var acumulador = Acumulador()
        datos.withUnsafeBytes { acumulador.anadir(bloque: $0) }
        return try acumulador.terminar()
    }

    func leerBloqueando(url: URL, progreso: (@Sendable (ProgresoLectura) -> Void)?,
                        cancelado: () -> Bool) throws -> ResultadoLectura {
        let total: Int64
        let fichero: FileHandle
        do {
            let atributos = try FileManager.default.attributesOfItem(atPath: url.path)
            total = (atributos[.size] as? NSNumber)?.int64Value ?? 0
            fichero = try FileHandle(forReadingFrom: url)
        } catch {
            throw ErrorLectura.sinPermiso
        }
        defer { try? fichero.close() }
        guard total <= limiteBytes else {
            throw ErrorLectura.demasiadoGrande(bytes: total, limite: limiteBytes)
        }

        var acumulador = Acumulador()
        var leidos: Int64 = 0
        progreso?(ProgresoLectura(bytesLeidos: 0, bytesTotales: total))
        while true {
            if cancelado() { throw ErrorLectura.cancelado }
            let bloque: Data
            do {
                bloque = try fichero.read(upToCount: LectorNDJSON.tamanoBloque) ?? Data()
            } catch {
                throw ErrorLectura.sinPermiso
            }
            if bloque.isEmpty { break }
            leidos += Int64(bloque.count)
            guard leidos <= limiteBytes else {
                throw ErrorLectura.demasiadoGrande(bytes: leidos, limite: limiteBytes)
            }
            bloque.withUnsafeBytes { acumulador.anadir(bloque: $0) }
            progreso?(ProgresoLectura(bytesLeidos: leidos, bytesTotales: max(total, leidos)))
        }
        return try acumulador.terminar()
    }
}

/// Parte los bloques en líneas y convierte cada línea en un registro.
struct Acumulador {
    private(set) var resultado = ResultadoLectura()
    /// Trozo de línea que quedó a medias al final del bloque anterior.
    private var resto: [UInt8] = []
    private var primeraLinea = true
    private var sinIdentificador = 0

    mutating func anadir(bloque: UnsafeRawBufferPointer) {
        var inicio = 0
        let n = bloque.count
        var i = 0
        while i < n {
            if bloque[i] == 10 {
                let trozo = UnsafeRawBufferPointer(rebasing: bloque[inicio..<i])
                if resto.isEmpty {
                    linea(trozo)
                } else {
                    resto.append(contentsOf: trozo)
                    let completa = resto
                    resto.removeAll(keepingCapacity: true)
                    completa.withUnsafeBytes { linea($0) }
                }
                inicio = i + 1
            }
            i += 1
        }
        if inicio < n {
            resto.append(contentsOf: UnsafeRawBufferPointer(rebasing: bloque[inicio..<n]))
        }
    }

    mutating func terminar() throws -> ResultadoLectura {
        if !resto.isEmpty {
            let ultima = resto
            resto = []
            ultima.withUnsafeBytes { linea($0) }
        }
        if resultado.accesos.isEmpty && resultado.red.isEmpty {
            throw resultado.lineasTotales == 0 ? ErrorLectura.vacio : ErrorLectura.noEsInforme
        }
        return resultado
    }

    private mutating func linea(_ cruda: UnsafeRawBufferPointer) {
        var desde = 0
        var hasta = cruda.count
        if primeraLinea {
            primeraLinea = false
            if hasta >= 3, cruda[0] == 0xEF, cruda[1] == 0xBB, cruda[2] == 0xBF { desde = 3 }
        }
        while desde < hasta, Acumulador.esBlanco(cruda[desde]) { desde += 1 }
        while hasta > desde, Acumulador.esBlanco(cruda[hasta - 1]) { hasta -= 1 }
        guard desde < hasta else { return }
        resultado.lineasTotales += 1

        guard cruda[desde] == 123, let base = cruda.baseAddress else {  // «{»
            resultado.lineasIlegibles += 1
            return
        }
        let datos = Data(bytesNoCopy: UnsafeMutableRawPointer(mutating: base + desde),
                         count: hasta - desde, deallocator: .none)
        guard let objeto = (try? JSONSerialization.jsonObject(with: datos)) as? [String: Any] else {
            resultado.lineasIlegibles += 1
            return
        }
        switch objeto["type"] as? String {
        case "access":
            if let registro = acceso(objeto) {
                resultado.accesos.append(registro)
            } else {
                resultado.lineasIlegibles += 1
            }
        case "networkActivity":
            if let registro = Acumulador.red(objeto) {
                resultado.red.append(registro)
            } else {
                resultado.lineasIlegibles += 1
            }
        default:
            // Las exportaciones de las betas de iOS 15 empiezan con una cabecera `_marker`:
            // es un registro conocido sin datos, no cuenta como «no reconocido».
            if objeto["_marker"] == nil { resultado.registrosNoReconocidos += 1 }
        }
    }

    private static func esBlanco(_ c: UInt8) -> Bool { c == 32 || c == 13 || c == 9 }

    private static func fecha(_ objeto: [String: Any], _ claves: String...) -> Date? {
        for clave in claves {
            if let texto = objeto[clave] as? String, let fecha = FechaISO.interpretar(texto) {
                return fecha
            }
        }
        return nil
    }

    private mutating func acceso(_ o: [String: Any]) -> RegistroAcceso? {
        let accesor = o["accessor"] as? [String: Any]
        guard let app = (accesor?["identifier"] as? String) ?? (o["bundleID"] as? String),
              !app.isEmpty,
              let categoria = o["category"] as? String,
              let fecha = Acumulador.fecha(o, "timeStamp", "timestamp")
        else { return nil }

        let clase: ClaseAcceso
        switch o["kind"] as? String {
        case "intervalBegin": clase = .inicio
        case "intervalEnd": clase = .fin
        default: clase = .instante      // «event» de las betas y cualquier valor desconocido
        }
        let id: String
        if let propio = o["identifier"] as? String, !propio.isEmpty {
            id = propio
        } else {
            sinIdentificador += 1
            id = "sin-identificador-\(sinIdentificador)"
        }
        let emisor = ((o["broadcaster"] as? [String: Any])?["identifier"] as? String)
        return RegistroAcceso(app: app, categoria: Categoria(crudo: categoria), idIntervalo: id,
                              clase: clase, fecha: fecha, emisor: emisor,
                              fueraDeProceso: o["outOfProcess"] as? Bool)
    }

    private static let clavesDeRed: Set<String> = [
        "type", "bundleID", "domain", "domainOwner", "context", "firstTimeStamp", "timeStamp",
        "timestamp", "hits", "initiatedType", "domainType"
    ]

    private static func red(_ o: [String: Any]) -> RegistroRed? {
        guard let app = o["bundleID"] as? String, !app.isEmpty,
              let dominio = o["domain"] as? String, !dominio.isEmpty
        else { return nil }
        let ultima = fecha(o, "timeStamp", "timestamp")
        let primera = fecha(o, "firstTimeStamp", "firstTimestamp")
        guard let unaFecha = ultima ?? primera else { return nil }

        var extras: [String: String] = [:]
        for (clave, valor) in o where !clavesDeRed.contains(clave) {
            extras[clave] = texto(valor)
        }
        return RegistroRed(
            app: app, dominio: dominio,
            dueno: o["domainOwner"] as? String ?? "",
            contexto: o["context"] as? String ?? "",
            primera: min(primera ?? unaFecha, ultima ?? unaFecha),
            ultima: max(primera ?? unaFecha, ultima ?? unaFecha),
            veces: max(0, entero(o["hits"]) ?? 1),
            iniciadaPor: Iniciador(crudo: o["initiatedType"] as? String ?? ""),
            tipoApple: entero(o["domainType"]),
            extras: extras)
    }

    private static func entero(_ valor: Any?) -> Int? {
        if let texto = valor as? String { return Int(texto) }
        if let numero = valor as? NSNumber { return numero.intValue }
        return nil
    }

    private static func texto(_ valor: Any) -> String {
        if let texto = valor as? String { return texto }
        if let numero = valor as? NSNumber { return numero.stringValue }
        if valor is NSNull { return "null" }
        if JSONSerialization.isValidJSONObject(valor),
           let datos = try? JSONSerialization.data(withJSONObject: valor, options: [.sortedKeys]),
           let texto = String(data: datos, encoding: .utf8) {
            return texto
        }
        return String(describing: valor)
    }
}
