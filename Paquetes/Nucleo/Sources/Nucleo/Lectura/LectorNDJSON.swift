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

    /// Un registro real ocupa unos cientos de bytes. Una línea mayor que esto se descarta sin
    /// guardarla: un fichero sin saltos de línea no debe acabar entero en memoria.
    static let lineaMaxima = 256 * 1024
    /// Un nombre de dominio tiene como mucho 253 caracteres; se deja margen.
    static let nombreMaximo = 1024
    /// Tope de `hits` por registro: sumar valores absurdos desbordaría `Int`.
    static let vecesMaximas = 1_000_000_000
    /// Un informe de 7 días tiene decenas de miles de registros. Guardar un millón llegó
    /// a 1,6 GB de memoria (medido en Linux), y iOS cerraría la app: el tope es la mitad.
    public static let limiteRegistrosPorDefecto = 500_000

    public let limiteBytes: Int64
    public let limiteRegistros: Int

    public init(limiteBytes: Int64 = LectorNDJSON.limitePorDefecto,
                limiteRegistros: Int = LectorNDJSON.limiteRegistrosPorDefecto) {
        self.limiteBytes = limiteBytes
        self.limiteRegistros = limiteRegistros
    }

    private func comprobar(_ acumulador: Acumulador, bytes: Int64) throws {
        guard acumulador.registros <= limiteRegistros else {
            throw ErrorLectura.demasiadoGrande(bytes: bytes, limite: limiteBytes)
        }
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
        let resultado = try acumulador.terminar()
        try comprobar(acumulador, bytes: Int64(datos.count))
        return resultado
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
            // En Apple, `FileHandle` devuelve datos autoliberados: sin esto se acumularían.
            let cuantos: Int = try enPiscina {
                let bloque: Data
                do {
                    bloque = try fichero.read(upToCount: LectorNDJSON.tamanoBloque) ?? Data()
                } catch {
                    throw ErrorLectura.sinPermiso
                }
                bloque.withUnsafeBytes { acumulador.anadir(bloque: $0) }
                return bloque.count
            }
            if cuantos == 0 { break }
            leidos += Int64(cuantos)
            try comprobar(acumulador, bytes: total)
            guard leidos <= limiteBytes else {
                throw ErrorLectura.demasiadoGrande(bytes: leidos, limite: limiteBytes)
            }
            progreso?(ProgresoLectura(bytesLeidos: leidos, bytesTotales: max(total, leidos)))
        }
        let resultado = try acumulador.terminar()
        try comprobar(acumulador, bytes: total)
        return resultado
    }
}

private func enPiscina<T>(_ cuerpo: () throws -> T) rethrows -> T {
    #if canImport(ObjectiveC)
    return try autoreleasepool(invoking: cuerpo)
    #else
    return try cuerpo()
    #endif
}

/// Parte los bloques en líneas y convierte cada línea en un registro.
struct Acumulador {
    private(set) var resultado = ResultadoLectura()
    /// Trozo de línea que quedó a medias al final del bloque anterior.
    private var resto: [UInt8] = []
    private var primeraLinea = true
    private var sinIdentificador = 0
    /// La línea en curso ya pasó de `lineaMaxima`: se salta hasta el siguiente salto de línea.
    private var descartando = false

    var registros: Int { resultado.accesos.count + resultado.red.count }

    mutating func anadir(bloque: UnsafeRawBufferPointer) {
        guard let base = bloque.baseAddress else { return }
        let n = bloque.count
        var inicio = 0
        while inicio < n {
            // `memchr` busca el salto de línea mucho más deprisa que un bucle byte a byte.
            guard let salto = memchr(base + inicio, 10, n - inicio) else { break }
            let fin = base.distance(to: UnsafeRawPointer(salto))
            let trozo = UnsafeRawBufferPointer(rebasing: bloque[inicio..<fin])
            if descartando {
                descartando = false
            } else if resto.count + trozo.count > LectorNDJSON.lineaMaxima {
                descartar()
                descartando = false
            } else if resto.isEmpty {
                linea(trozo)
            } else {
                resto.append(contentsOf: trozo)
                let completa = resto
                resto.removeAll(keepingCapacity: true)
                completa.withUnsafeBytes { linea($0) }
            }
            inicio = fin + 1
        }
        if inicio < n, !descartando {
            if resto.count + n - inicio > LectorNDJSON.lineaMaxima {
                descartar()
            } else {
                resto.append(contentsOf: UnsafeRawBufferPointer(rebasing: bloque[inicio..<n]))
            }
        }
    }

    /// Cuenta la línea en curso como ilegible y suelta lo que se había guardado de ella.
    private mutating func descartar() {
        resto = []
        descartando = true
        primeraLinea = false
        resultado.lineasTotales += 1
        resultado.lineasIlegibles += 1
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

        guard cruda[desde] == 123,   // «{»
              let objeto = ValorJSON.analizar(UnsafeRawBufferPointer(rebasing: cruda[desde..<hasta]))?.objeto
        else {
            resultado.lineasIlegibles += 1
            return
        }
        switch objeto["type"]?.texto {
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

    private static func fecha(_ objeto: [String: ValorJSON], _ claves: String...) -> Date? {
        for clave in claves {
            if let texto = objeto[clave]?.texto, let fecha = FechaISO.interpretar(texto) {
                return fecha
            }
        }
        return nil
    }

    private mutating func acceso(_ o: [String: ValorJSON]) -> RegistroAcceso? {
        guard let app = o["accessor"]?.objeto?["identifier"]?.texto ?? o["bundleID"]?.texto,
              !app.isEmpty, app.utf8.count <= LectorNDJSON.nombreMaximo,
              let categoria = o["category"]?.texto,
              let fecha = Acumulador.fecha(o, "timeStamp", "timestamp")
        else { return nil }

        let clase: ClaseAcceso
        switch o["kind"]?.texto {
        case "intervalBegin": clase = .inicio
        case "intervalEnd": clase = .fin
        default: clase = .instante      // «event» de las betas y cualquier valor desconocido
        }
        let id: String
        if let propio = o["identifier"]?.texto, !propio.isEmpty {
            id = propio
        } else {
            sinIdentificador += 1
            id = "sin-identificador-\(sinIdentificador)"
        }
        return RegistroAcceso(app: app, categoria: Categoria(crudo: categoria), idIntervalo: id,
                              clase: clase, fecha: fecha,
                              emisor: o["broadcaster"]?.objeto?["identifier"]?.texto,
                              fueraDeProceso: o["outOfProcess"]?.booleano)
    }

    private static let clavesDeRed: Set<String> = [
        "type", "bundleID", "domain", "domainOwner", "context", "firstTimeStamp", "timeStamp",
        "timestamp", "hits", "initiatedType", "domainType"
    ]

    private static func red(_ o: [String: ValorJSON]) -> RegistroRed? {
        guard let app = o["bundleID"]?.texto, !app.isEmpty, app.utf8.count <= LectorNDJSON.nombreMaximo,
              let dominio = o["domain"]?.texto, !dominio.isEmpty,
              dominio.utf8.count <= LectorNDJSON.nombreMaximo
        else { return nil }
        let ultima = fecha(o, "timeStamp", "timestamp")
        let primera = fecha(o, "firstTimeStamp", "firstTimestamp")
        guard let unaFecha = ultima ?? primera else { return nil }

        var extras: [String: String] = [:]
        if o.count > 10 || o.keys.contains(where: { !clavesDeRed.contains($0) }) {
            for (clave, valor) in o where !clavesDeRed.contains(clave) {
                extras[clave] = valor.descripcion
            }
        }
        return RegistroRed(
            app: app, dominio: dominio,
            dueno: o["domainOwner"]?.texto ?? "",
            contexto: o["context"]?.texto ?? "",
            primera: min(primera ?? unaFecha, ultima ?? unaFecha),
            ultima: max(primera ?? unaFecha, ultima ?? unaFecha),
            veces: min(max(0, o["hits"]?.entero ?? 1), LectorNDJSON.vecesMaximas),
            iniciadaPor: Iniciador(crudo: o["initiatedType"]?.texto ?? ""),
            tipoApple: o["domainType"]?.entero,
            extras: extras)
    }
}
