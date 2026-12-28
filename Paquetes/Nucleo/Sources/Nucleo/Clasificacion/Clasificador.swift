import Foundation

/// A qué se dedica el servicio que hay detrás de un dominio, según el catálogo propio.
public enum CategoriaEmpresa: String, Sendable, Codable, CaseIterable, Hashable {
    case analitica, publicidad, atribucion, fallos, notificaciones, social, pagos, mapas
    case infraestructura, apple, otros

    /// Analítica, publicidad y atribución cuentan como rastreo en los totales.
    public var cuentaComoRastreo: Bool {
        self == .analitica || self == .publicidad || self == .atribucion
    }
}

/// Una entrada del catálogo propio (`Recursos/catalogo.json`, obra del equipo, CC0).
public struct EntradaCatalogo: Sendable, Codable, Hashable {
    public var sufijo: String
    public var empresa: String
    public var servicio: String
    public var categoria: CategoriaEmpresa
    /// Dirección leída que la confirma. El fichero guarda además `prueba` (el texto encontrado allí) y,
    /// a veces, `titular`: los vigila `Herramientas/comprobar-catalogo.mjs`; la app no los usa.
    public var fuente: String
    /// Fecha de la última revisión, «AAAA-MM-DD».
    public var revisado: String

    public init(sufijo: String, empresa: String, servicio: String, categoria: CategoriaEmpresa,
                fuente: String, revisado: String) {
        self.sufijo = sufijo
        self.empresa = empresa
        self.servicio = servicio
        self.categoria = categoria
        self.fuente = fuente
        self.revisado = revisado
    }
}

/// Algo que una fuente concreta dice de un dominio. Nunca es un veredicto: la interfaz muestra
/// quién lo dice y nada más. Un dominio sin señales es «Sin señales conocidas», no «seguro».
public enum Senal: Hashable, Sendable, Codable {
    /// Apple lo marca en el propio informe (`domainType == 1`).
    case apple
    /// Está en el catálogo propio.
    case catalogo(empresa: String, servicio: String, categoria: CategoriaEmpresa)

    public var cuentaComoRastreo: Bool {
        switch self {
        case .apple: true
        case .catalogo(_, _, let categoria): categoria.cuentaComoRastreo
        }
    }

    /// Identificador de la fuente en `Fuentes`: `apple` o `catalogo`.
    public var idFuente: String {
        switch self {
        case .apple: "apple"
        case .catalogo: "catalogo"
        }
    }

    /// Nombre estable del tipo de señal, para identificadores y claves de cadenas.
    public var clave: String {
        switch self {
        case .apple: "apple"
        case .catalogo: "catalogo"
        }
    }
}

/// Dice qué señales tiene un dominio según la marca de Apple y el catálogo propio.
public struct Clasificador: Sendable {
    private let catalogo: [String: EntradaCatalogo]
    public let sufijos: SufijosPublicos

    /// Número de sufijos en el catálogo.
    public var totalCatalogo: Int { catalogo.count }

    public init(catalogo: [EntradaCatalogo], sufijos: SufijosPublicos) {
        var porSufijo: [String: EntradaCatalogo] = [:]
        for entrada in catalogo { porSufijo[entrada.sufijo.lowercased()] = entrada }
        self.catalogo = porSufijo
        self.sufijos = sufijos
    }

    /// Carga el catálogo y los sufijos del paquete. Lee unas 10 000 reglas: llámalo fuera del actor
    /// principal y guarda el resultado.
    public static func empaquetado() throws -> Clasificador {
        Clasificador(
            catalogo: try catalogoEmpaquetado(),
            sufijos: SufijosPublicos(texto: try Recursos.texto("sufijos", "txt")))
    }

    /// El catálogo propio completo.
    public static func catalogoEmpaquetado() throws -> [EntradaCatalogo] {
        try Recursos.json([EntradaCatalogo].self, "catalogo")
    }

    /// Minúsculas, sin espacios alrededor y sin el punto final.
    public func normalizar(_ dominio: String) -> String {
        var texto = dominio.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        while texto.hasSuffix(".") { texto.removeLast() }
        return texto
    }

    /// `true` si el texto es una dirección IP (v4 o v6) y no un nombre.
    public func esIP(_ dominioNormalizado: String) -> Bool {
        if dominioNormalizado.contains(":") { return true }
        let partes = dominioNormalizado.split(separator: ".", omittingEmptySubsequences: false)
        return partes.count == 4 && partes.allSatisfy { parte in
            !parte.isEmpty && parte.count <= 3 && parte.utf8.allSatisfy { $0 >= 48 && $0 <= 57 }
        }
    }

    /// Dominio registrable (`a.b.ejemplo.co.uk` → `ejemplo.co.uk`). Una IP se devuelve tal cual.
    public func registrable(_ dominio: String) -> String {
        let normal = normalizar(dominio)
        if normal.isEmpty || esIP(normal) { return normal }
        return sufijos.registrable(normal)
    }

    /// Los nombres que se buscan en el catálogo: el dominio y cada sufijo suyo hasta el dominio
    /// registrable, del más largo al más corto. Nunca el sufijo público solo.
    func candidatos(_ normal: String) -> [String] {
        if normal.isEmpty { return [] }
        if esIP(normal) { return [normal] }
        let registrable = sufijos.registrable(normal)
        var lista = [normal]
        var actual = Substring(normal)
        while actual.count > registrable.count, let punto = actual.firstIndex(of: ".") {
            actual = actual[actual.index(after: punto)...]
            lista.append(String(actual))
        }
        return lista
    }

    /// La entrada del catálogo que casa con el dominio (la del sufijo más largo), si la hay.
    public func entradaCatalogo(_ dominio: String) -> EntradaCatalogo? {
        for candidato in candidatos(normalizar(dominio)) {
            if let entrada = catalogo[candidato] { return entrada }
        }
        return nil
    }

    /// Las señales de un dominio, en orden fijo: Apple y catálogo. Lista vacía = «Sin señales conocidas».
    /// - Parameter marcadoPorApple: algún registro de ese dominio trae `domainType == 1`.
    public func senales(dominio: String, marcadoPorApple: Bool) -> [Senal] {
        var senales: [Senal] = []
        if marcadoPorApple { senales.append(.apple) }
        if let entrada = entradaCatalogo(dominio) {
            senales.append(.catalogo(empresa: entrada.empresa, servicio: entrada.servicio,
                                     categoria: entrada.categoria))
        }
        return senales
    }
}

/// Da nombre a una app a partir de su identificador de paquete. El informe no trae el nombre y
/// la app no lo consulta en internet.
public struct NombresApps: Sendable {
    private let conocidas: [String: String]
    private let alias: [String: String]

    /// - Parameters:
    ///   - conocidas: tabla identificador → nombre.
    ///   - alias: nombres que ha puesto el usuario; mandan sobre todo lo demás.
    public init(conocidas: [String: String], alias: [String: String] = [:]) {
        var enMinusculas: [String: String] = [:]
        for (id, nombre) in conocidas { enMinusculas[id.lowercased()] = nombre }
        self.conocidas = enMinusculas
        self.alias = alias
    }

    /// Usa la tabla propia del paquete (`Recursos/apps-conocidas.json`).
    /// En inglés, `apps-conocidas-en.json` sustituye los nombres que cambian y los del ejemplo.
    public static func empaquetado(alias: [String: String] = [:], idioma: Idioma = .es) -> NombresApps {
        var tabla = (try? Recursos.json([String: String].self, "apps-conocidas")) ?? [:]
        if idioma == .en {
            let ingles = (try? Recursos.json([String: String].self, "apps-conocidas-en")) ?? [:]
            tabla.merge(ingles) { _, nuevo in nuevo }
        }
        return NombresApps(conocidas: tabla, alias: alias)
    }

    /// Orden: alias del usuario; tabla propia; último componente del identificador con mayúscula
    /// inicial. La interfaz muestra siempre el identificador debajo.
    public func nombre(_ id: String) -> String {
        if let propio = alias[id]?.trimmingCharacters(in: .whitespacesAndNewlines), !propio.isEmpty {
            return propio
        }
        if let conocido = conocidas[id.lowercased()] { return conocido }
        return NombresApps.deducido(id)
    }

    /// `com.example.linterna` → «Linterna».
    public static func deducido(_ id: String) -> String {
        let ultimo = id.split(separator: ".").last.map(String.init) ?? id
        guard let inicial = ultimo.first else { return id }
        return inicial.uppercased() + ultimo.dropFirst()
    }
}
