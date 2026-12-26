import Foundation

// Tipos que consumen las pantallas. Son valores ya calculados: la interfaz no analiza nada.
// Los produce un `MotorInformes` (el adaptador del paquete Nucleo).

/// Categoría de sensor o dato del informe de iOS.
enum CategoriaVista: Hashable, Sendable {
    case camara, contactos, ubicacion, multimedia, microfono, fotos, grabacionPantalla
    case otra(String)

    /// Valor estable para identificadores de accesibilidad y ordenación.
    var clave: String {
        switch self {
        case .camara: return "camara"
        case .contactos: return "contactos"
        case .ubicacion: return "ubicacion"
        case .multimedia: return "multimedia"
        case .microfono: return "microfono"
        case .fotos: return "fotos"
        case .grabacionPantalla: return "grabacionPantalla"
        case .otra(let valor): return "otra." + valor
        }
    }

    /// Símbolo SF de la sección 8.1 del diseño.
    var simbolo: String {
        switch self {
        case .camara: return "camera"
        case .contactos: return "person.crop.circle"
        case .ubicacion: return "location"
        case .multimedia: return "music.note"
        case .microfono: return "mic"
        case .fotos: return "photo.on.rectangle"
        case .grabacionPantalla: return "record.circle"
        case .otra: return "questionmark.circle"
        }
    }

    /// Nombre con mayúscula inicial: «Cámara».
    var nombre: String {
        switch self {
        case .otra(let valor): return L("categoria.otra", valor)
        default: return L("categoria." + clave)
        }
    }

    /// Nombre con artículo para frases: «la cámara».
    var nombreEnFrase: String {
        switch self {
        case .otra(let valor): return L("categoria.otra.frase", valor)
        default: return L("categoria." + clave + ".frase")
        }
    }
}

/// Categoría de una empresa o servicio del catálogo propio.
enum CategoriaEmpresaVista: String, Sendable, CaseIterable {
    case analitica, publicidad, atribucion, fallos, notificaciones, social, pagos, mapas
    case infraestructura, apple, otros

    var cuentaComoRastreo: Bool {
        self == .analitica || self == .publicidad || self == .atribucion
    }

    var nombre: String { L("empresa." + rawValue) }
    var explicacion: String { L("empresa." + rawValue + ".explicacion") }
}

/// Una señal sobre un dominio. Nunca es un veredicto: siempre lleva su fuente.
enum SenalVista: Hashable, Sendable {
    case apple
    case listaRastreo
    case listaPublicidad
    case catalogo(empresa: String, servicio: String, categoria: CategoriaEmpresaVista)

    var cuentaComoRastreo: Bool {
        switch self {
        case .apple, .listaRastreo, .listaPublicidad: return true
        case .catalogo(_, _, let categoria): return categoria.cuentaComoRastreo
        }
    }

    var nombre: String {
        switch self {
        case .apple: return L("senal.apple")
        case .listaRastreo: return L("senal.rastreo")
        case .listaPublicidad: return L("senal.publicidad")
        case .catalogo: return L("senal.catalogo")
        }
    }

    var clave: String {
        switch self {
        case .apple: return "apple"
        case .listaRastreo: return "rastreo"
        case .listaPublicidad: return "publicidad"
        case .catalogo: return "catalogo"
        }
    }
}

/// Un uso de un sensor: de inicio a fin, o un instante si falta un extremo.
struct SesionVista: Identifiable, Hashable, Sendable {
    let id: Int
    let app: String
    let categoria: CategoriaVista
    let inicio: Date?
    let fin: Date?
    let emisor: String?
    /// Registro de un solo instante (sin intervalo), como los `event` de las betas de iOS 15.
    var esInstante = false
    /// Si el motor ya sabe que la sesión toca la franja de 00:00 a 06:00; si no, se deduce.
    var tocaMadrugada: Bool?

    /// Duración conocida solo si están los dos extremos.
    var duracion: TimeInterval? {
        guard !esInstante, let inicio, let fin, fin >= inicio else { return nil }
        return fin.timeIntervalSince(inicio)
    }

    /// Fecha que sitúa la sesión en el tiempo: el inicio, o el fin si no hay inicio.
    var momento: Date { inicio ?? fin ?? Date(timeIntervalSince1970: 0) }

    /// Inicio sin fin: «sin cierre registrado».
    var sinCierre: Bool { !esInstante && inicio != nil && fin == nil }

    var esDeMadrugada: Bool { tocaMadrugada ?? Formato.esMadrugada(momento) }
}

/// Cuánto habló una app con un dominio.
struct UsoDominioVista: Hashable, Sendable {
    let app: String
    let veces: Int
    let primera: Date
    let ultima: Date
}

/// Un dominio registrable con sus subdominios agrupados.
struct DominioVista: Identifiable, Hashable, Sendable {
    var id: String { registrable }
    let registrable: String
    let subdominios: [String]
    let senales: [SenalVista]
    let senaladoPorApple: Bool
    let dueno: String
    let porApp: [UsoDominioVista]
    let contextos: [String]
    let bruto: [ParBruto]
    /// Para cada señal, los nombres de host que la tienen: una lista puede señalar solo uno de los
    /// subdominios agrupados, y la ficha tiene que decir cuál.
    var hostsPorSenal: [SenalVista: [String]] = [:]

    var esRastreo: Bool { senales.contains { $0.cuentaComoRastreo } }
    var veces: Int { porApp.reduce(0) { $0 + $1.veces } }

    /// Empresa, servicio y categoría si el catálogo los conoce.
    var ficha: (empresa: String, servicio: String, categoria: CategoriaEmpresaVista)? {
        for senal in senales {
            if case .catalogo(let empresa, let servicio, let categoria) = senal {
                return (empresa, servicio, categoria)
            }
        }
        return nil
    }

    /// El catálogo conoce más de un servicio bajo este dominio (por ejemplo, `google.com`).
    var tieneVariosServicios: Bool {
        senales.filter { $0.clave == "catalogo" }.count > 1
    }

    /// «Google · Firebase Analytics», el dueño que declara iOS, o nada.
    var quien: String? {
        if let ficha {
            if tieneVariosServicios { return ficha.empresa }
            return ficha.servicio.isEmpty || ficha.servicio == ficha.empresa
                ? ficha.empresa : ficha.empresa + " · " + ficha.servicio
        }
        return dueno.isEmpty ? nil : dueno
    }
}

struct ParBruto: Hashable, Sendable {
    let clave: String
    let valor: String
}

/// Punto del reguero: un dominio con el que habló una app.
struct PuntoReguero: Hashable, Sendable {
    let veces: Int
    let esRastreo: Bool
}

struct AppVista: Identifiable, Hashable, Sendable {
    let id: String
    let nombreDeducido: String
    let sesiones: [SesionVista]
    /// Dominios registrables con los que habló, de más a menos veces.
    let dominios: [String]
    let dominiosRastreo: Int
    let reguero: [PuntoReguero]
    /// Señales de los hosts con los que habló esta app, por dominio registrable. Otra app puede
    /// haber hablado con un subdominio señalado que esta no tocó.
    var senales: [String: [SenalVista]] = [:]

    var accesos: Int { sesiones.count }

    /// Categorías usadas, de más a menos sesiones.
    var categorias: [CategoriaVista] {
        var cuenta: [CategoriaVista: Int] = [:]
        for sesion in sesiones { cuenta[sesion.categoria, default: 0] += 1 }
        return cuenta.sorted { ($0.value, $1.key.clave) > ($1.value, $0.key.clave) }.map(\.key)
    }
}

enum ReglaHallazgo: String, Sendable {
    case masRastreo, madrugada, muchaUbicacion, sesionLarga, dominioComun, sinRastreo
}

struct HallazgoVista: Identifiable, Hashable, Sendable {
    let id: Int
    let regla: ReglaHallazgo
    let app: String?
    let categoria: CategoriaVista?
    let dominio: String?
    let valor: Double
    let detalle: [String]
}

struct InformeVista: Identifiable, Sendable {
    let id: UUID
    let importado: Date
    let nombreFichero: String
    let esEjemplo: Bool
    let desde: Date
    let hasta: Date
    let lineasIlegibles: Int
    let apps: [AppVista]
    let dominios: [DominioVista]
    let hallazgos: [HallazgoVista]
    let versionListas: String

    var sesiones: [SesionVista] { apps.flatMap(\.sesiones) }
    var totalAccesos: Int { apps.reduce(0) { $0 + $1.accesos } }
    var totalRastreo: Int { dominios.filter(\.esRastreo).count }

    func app(_ id: String) -> AppVista? { apps.first { $0.id == id } }
    func dominio(_ registrable: String) -> DominioVista? { dominios.first { $0.registrable == registrable } }

    /// Días del periodo, para los ejes de los gráficos.
    var dias: [Date] { Formato.dias(desde: desde, hasta: hasta) }
}

/// Fila del historial: lo justo para listar sin cargar el informe entero.
struct EntradaIndice: Identifiable, Hashable, Sendable {
    let id: UUID
    let importado: Date
    let desde: Date
    let hasta: Date
    let apps: Int
    let esEjemplo: Bool
    let nombreFichero: String
}

struct CambioPorApp: Identifiable, Hashable, Sendable {
    var id: String { app }
    let app: String
    let elementos: [String]
}

struct SensoresNuevos: Identifiable, Hashable, Sendable {
    var id: String { app }
    let app: String
    let categorias: [CategoriaVista]
}

struct ComparacionVista: Sendable {
    let nuevo: EntradaIndice
    let anterior: EntradaIndice
    let appsNuevas: [String]
    let rastreoNuevo: [CambioPorApp]
    let sensoresNuevos: [SensoresNuevos]

    var sinCambios: Bool { appsNuevas.isEmpty && rastreoNuevo.isEmpty && sensoresNuevos.isEmpty }
}

/// Una fuente de datos o un recurso de terceros, para «Fuentes y licencias».
struct FuenteDatos: Identifiable, Hashable, Sendable {
    var id: String { nombre }
    let nombre: String
    let licencia: String
    let fecha: String
    let dominios: Int?
    let direccion: String
    /// Texto de atribución que pide la licencia, si lo hay.
    var atribucion = ""
    /// Dirección del texto de la licencia. CC BY-SA obliga a darla con cada copia.
    var direccionLicencia = ""
}

enum FormatoExportacion: String, CaseIterable, Sendable, Identifiable {
    case resumenMarkdown, dominiosCSV, accesosCSV
    var id: String { rawValue }
}

struct FicheroExportado: Identifiable, Sendable {
    var id: String { formato.rawValue }
    let formato: FormatoExportacion
    let direccion: URL
    let bytes: Int64
}

enum ErrorImportacion: Error, Sendable, Equatable {
    case noEsInforme, vacio, demasiadoGrande, sinPermiso
    /// El fichero se leyó pero no se pudo guardar o analizar (por ejemplo, sin espacio libre).
    case interno
}
