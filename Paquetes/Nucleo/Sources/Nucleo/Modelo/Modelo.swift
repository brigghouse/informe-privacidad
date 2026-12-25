import Foundation

/// Sensor o dato al que accede una app, según la clave `category` del informe.
public enum Categoria: Hashable, Sendable, Codable, Comparable {
    case camara, contactos, ubicacion, multimedia, microfono, fotos, grabacionPantalla
    /// Valor que este lector no conoce. Se conserva tal cual y se muestra como «Otro (valor)».
    case otra(String)

    /// Las siete categorías que documenta Apple, en orden fijo.
    public static let conocidas: [Categoria] = [
        .camara, .contactos, .ubicacion, .multimedia, .microfono, .fotos, .grabacionPantalla
    ]

    private static let porCrudo: [String: Categoria] = [
        "camera": .camara, "contacts": .contactos, "location": .ubicacion,
        "mediaLibrary": .multimedia, "microphone": .microfono, "photos": .fotos,
        "screenRecording": .grabacionPantalla
    ]

    /// Crea la categoría a partir del valor que trae el fichero.
    public init(crudo: String) {
        self = Categoria.porCrudo[crudo] ?? .otra(crudo)
    }

    /// Valor tal como aparece en el fichero (`camera`, `location`…).
    public var crudo: String {
        switch self {
        case .camara: "camera"
        case .contactos: "contacts"
        case .ubicacion: "location"
        case .multimedia: "mediaLibrary"
        case .microfono: "microphone"
        case .fotos: "photos"
        case .grabacionPantalla: "screenRecording"
        case .otra(let valor): valor
        }
    }

    /// Nombre estable para identificadores de accesibilidad y claves de cadenas.
    public var clave: String {
        switch self {
        case .camara: "camara"
        case .contactos: "contactos"
        case .ubicacion: "ubicacion"
        case .multimedia: "multimedia"
        case .microfono: "microfono"
        case .fotos: "fotos"
        case .grabacionPantalla: "grabacionPantalla"
        case .otra(let valor): "otra." + valor
        }
    }

    /// `true` si es una de las siete categorías documentadas.
    public var esConocida: Bool {
        if case .otra = self { return false }
        return true
    }

    private var orden: Int { Categoria.conocidas.firstIndex(of: self) ?? Categoria.conocidas.count }

    public static func < (a: Categoria, b: Categoria) -> Bool {
        a.orden != b.orden ? a.orden < b.orden : a.crudo < b.crudo
    }

    public init(from decoder: Decoder) throws {
        self.init(crudo: try decoder.singleValueContainer().decode(String.self))
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(crudo)
    }
}

/// Qué marca un registro de acceso: el inicio de un intervalo, su fin, o un instante suelto.
public enum ClaseAcceso: String, Sendable, Codable, Hashable {
    case inicio, fin, instante
}

/// Un registro `type: "access"` del informe.
public struct RegistroAcceso: Sendable, Codable, Hashable {
    public var app: String
    public var categoria: Categoria
    public var idIntervalo: String
    public var clase: ClaseAcceso
    public var fecha: Date
    /// Solo en `screenRecording`: app que emite la pantalla.
    public var emisor: String?
    /// Clave `outOfProcess`, fuera de la documentación.
    public var fueraDeProceso: Bool?

    public init(app: String, categoria: Categoria, idIntervalo: String, clase: ClaseAcceso,
                fecha: Date, emisor: String? = nil, fueraDeProceso: Bool? = nil) {
        self.app = app
        self.categoria = categoria
        self.idIntervalo = idIntervalo
        self.clase = clase
        self.fecha = fecha
        self.emisor = emisor
        self.fueraDeProceso = fueraDeProceso
    }
}

/// Quién inició una conexión, según `initiatedType`.
public enum Iniciador: Hashable, Sendable, Codable {
    /// `AppInitiated`: la app, por su cuenta.
    case app
    /// `NonAppInitiated`: el usuario, por ejemplo en un navegador dentro de la app.
    case usuario
    case desconocido(String)

    public init(crudo: String) {
        switch crudo {
        case "AppInitiated": self = .app
        case "NonAppInitiated": self = .usuario
        default: self = .desconocido(crudo)
        }
    }

    public var crudo: String {
        switch self {
        case .app: "AppInitiated"
        case .usuario: "NonAppInitiated"
        case .desconocido(let valor): valor
        }
    }

    public init(from decoder: Decoder) throws {
        self.init(crudo: try decoder.singleValueContainer().decode(String.self))
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(crudo)
    }
}

/// Un registro `type: "networkActivity"` del informe.
public struct RegistroRed: Sendable, Codable, Hashable {
    public var app: String
    public var dominio: String
    public var dueno: String
    /// Web que hizo la conexión, si la hay; vacío si no.
    public var contexto: String
    public var primera: Date
    public var ultima: Date
    public var veces: Int
    public var iniciadaPor: Iniciador
    /// `domainType`: 1 = Apple lo señala como dominio que puede perfilar; 2 = no.
    public var tipoApple: Int?
    /// Claves fuera de la documentación (`domainClassification`, `contextVerificationType`…),
    /// guardadas en bruto. La interfaz no las interpreta.
    public var extras: [String: String]

    public init(app: String, dominio: String, dueno: String = "", contexto: String = "",
                primera: Date, ultima: Date, veces: Int = 1, iniciadaPor: Iniciador = .app,
                tipoApple: Int? = nil, extras: [String: String] = [:]) {
        self.app = app
        self.dominio = dominio
        self.dueno = dueno
        self.contexto = contexto
        self.primera = primera
        self.ultima = ultima
        self.veces = veces
        self.iniciadaPor = iniciadaPor
        self.tipoApple = tipoApple
        self.extras = extras
    }
}

/// Lo que sale de leer un fichero.
public struct ResultadoLectura: Sendable, Codable, Equatable {
    public var accesos: [RegistroAcceso]
    public var red: [RegistroRed]
    /// Líneas con contenido (las vacías no cuentan).
    public var lineasTotales: Int
    /// Líneas que no son un objeto JSON, o registros conocidos a los que les falta lo esencial.
    public var lineasIlegibles: Int
    /// Objetos JSON válidos con un `type` que este lector no conoce (o sin `type`).
    public var registrosNoReconocidos: Int

    public init(accesos: [RegistroAcceso] = [], red: [RegistroRed] = [], lineasTotales: Int = 0,
                lineasIlegibles: Int = 0, registrosNoReconocidos: Int = 0) {
        self.accesos = accesos
        self.red = red
        self.lineasTotales = lineasTotales
        self.lineasIlegibles = lineasIlegibles
        self.registrosNoReconocidos = registrosNoReconocidos
    }

    /// Identificadores de todas las apps que aparecen, sin repetir.
    public var apps: Set<String> {
        var s = Set<String>()
        for a in accesos { s.insert(a.app) }
        for r in red { s.insert(r.app) }
        return s
    }

    /// Fecha más antigua y más reciente de cualquier registro, o `nil` si no hay ninguno.
    public var periodo: (desde: Date, hasta: Date)? {
        var minimo: Date?
        var maximo: Date?
        func ver(_ d: Date) {
            if minimo == nil || d < minimo! { minimo = d }
            if maximo == nil || d > maximo! { maximo = d }
        }
        for a in accesos { ver(a.fecha) }
        for r in red { ver(r.primera); ver(r.ultima) }
        guard let minimo, let maximo else { return nil }
        return (minimo, maximo)
    }
}

/// Un informe importado, tal como se guarda en disco. El análisis no se guarda: se recalcula.
public struct Informe: Sendable, Codable, Identifiable, Equatable {
    public var id: UUID
    public var importado: Date
    public var nombreFichero: String
    public var esEjemplo: Bool
    public var desde: Date
    public var hasta: Date
    public var lectura: ResultadoLectura
    /// Fecha de las listas con las que se importó (`Fuentes.versionListas`).
    public var versionListas: String

    public init(id: UUID = UUID(), lectura: ResultadoLectura, nombreFichero: String,
                esEjemplo: Bool, importado: Date = Date(), versionListas: String) {
        self.id = id
        self.importado = importado
        self.nombreFichero = nombreFichero
        self.esEjemplo = esEjemplo
        let periodo = lectura.periodo
        self.desde = periodo?.desde ?? importado
        self.hasta = periodo?.hasta ?? importado
        self.lectura = lectura
        self.versionListas = versionListas
    }

    /// Entrada ligera para la lista de informes.
    public var resumen: ResumenInforme {
        ResumenInforme(id: id, importado: importado, nombreFichero: nombreFichero,
                       esEjemplo: esEjemplo, desde: desde, hasta: hasta, apps: lectura.apps.count)
    }
}

/// Lo que la lista de informes necesita saber de cada uno sin cargarlo entero.
public struct ResumenInforme: Sendable, Codable, Identifiable, Equatable {
    public var id: UUID
    public var importado: Date
    public var nombreFichero: String
    public var esEjemplo: Bool
    public var desde: Date
    public var hasta: Date
    public var apps: Int

    public init(id: UUID, importado: Date, nombreFichero: String, esEjemplo: Bool,
                desde: Date, hasta: Date, apps: Int) {
        self.id = id
        self.importado = importado
        self.nombreFichero = nombreFichero
        self.esEjemplo = esEjemplo
        self.desde = desde
        self.hasta = hasta
        self.apps = apps
    }
}
