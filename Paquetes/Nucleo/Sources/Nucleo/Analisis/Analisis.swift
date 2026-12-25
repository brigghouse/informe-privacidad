import Foundation

/// Las cifras del resumen.
public struct Totales: Sendable, Equatable, Hashable {
    public let apps: Int
    /// Accesos a sensores y datos, contados como sesiones (un par inicio–fin cuenta una vez).
    public let accesos: Int
    /// Nombres de host distintos (`a.ejemplo.com` y `b.ejemplo.com` son dos).
    public let dominios: Int
    /// Nombres de host con alguna señal de rastreo.
    public let dominiosRastreo: Int
    /// Dominios registrables distintos (`a.ejemplo.com` y `b.ejemplo.com` son uno): lo que la
    /// interfaz enseña cuando agrupa.
    public let registrables: Int
    /// Dominios registrables con algún nombre de host con señal de rastreo.
    public let registrablesRastreo: Int

    public init(apps: Int, accesos: Int, dominios: Int, dominiosRastreo: Int,
                registrables: Int, registrablesRastreo: Int) {
        self.apps = apps
        self.accesos = accesos
        self.dominios = dominios
        self.dominiosRastreo = dominiosRastreo
        self.registrables = registrables
        self.registrablesRastreo = registrablesRastreo
    }
}

/// Cuánto habló una app con un dominio.
public struct UsoDominio: Sendable, Hashable, Codable {
    public var veces: Int
    public var primera: Date
    public var ultima: Date
    /// De esas veces, cuántas inició el usuario (`NonAppInitiated`).
    public var vecesUsuario: Int
}

/// Un dominio del informe con todo lo que se sabe de él.
public struct DominioAnalizado: Sendable, Identifiable, Hashable {
    public var id: String { dominio }
    /// Normalizado: minúsculas, sin punto final.
    public let dominio: String
    public let registrable: String
    /// `domainOwner` del informe; a menudo vacío.
    public let dueno: String
    public let senales: [Senal]
    public let esRastreo: Bool
    public let marcadoPorApple: Bool
    /// Valores de `domainType` vistos en sus registros; vacío si el fichero no trae la clave.
    public let tiposApple: [Int]
    /// Clave: identificador de la app.
    public let porApp: [String: UsoDominio]
    /// Webs (`context`) desde las que se contactó, sin repetir, ordenadas.
    public let contextos: [String]
    public let vecesTotales: Int
    public let primera: Date
    public let ultima: Date
    /// Claves no documentadas de sus registros, con los valores distintos vistos.
    public let extras: [String: [String]]
    public let catalogo: EntradaCatalogo?

    /// Las apps que lo contactaron, de más a menos veces.
    public var appsOrdenadas: [(app: String, uso: UsoDominio)] {
        porApp.map { (app: $0.key, uso: $0.value) }
            .sorted { ($1.uso.veces, $0.app) < ($0.uso.veces, $1.app) }
    }
}

/// Un punto del reguero: un dominio registrable con el que habló una app.
public struct PuntoReguero: Sendable, Hashable, Identifiable {
    public var id: String { registrable }
    public let registrable: String
    public let veces: Int
    public let esRastreo: Bool
}

/// Uso de una categoría de sensor por una app.
public struct UsoSensor: Sendable, Hashable, Identifiable {
    public var id: String { categoria.clave }
    public let categoria: Categoria
    public let sesiones: Int
    /// Suma de las duraciones conocidas, en segundos.
    public let tiempoTotal: TimeInterval
    public let ultima: Date
    public let deMadrugada: Int
}

/// Una app del informe.
public struct AppAnalizada: Sendable, Identifiable, Hashable {
    public let id: String
    public let nombre: String
    /// En orden cronológico.
    public let sesiones: [Sesion]
    /// Por categoría, de más a menos sesiones.
    public let sensores: [UsoSensor]
    /// Dominios contactados, de más a menos veces.
    public let dominios: [String]
    /// Nombres de host con señal de rastreo. Para enseñar, usa `registrablesRastreo`.
    public let dominiosRastreo: Int
    /// Un punto por dominio registrable, de más a menos veces.
    public let reguero: [PuntoReguero]
    /// Dominios registrables con los que esta app habló a través de algún host con señal de
    /// rastreo. Es la cuenta que enseñan la interfaz y el resumen exportado.
    public var registrablesRastreo: Int { reguero.lazy.filter(\.esRastreo).count }
    /// Conexiones totales (suma de `hits`).
    public let vecesRed: Int
}

/// Uso de una categoría por una app, dentro del resumen de la categoría.
public struct UsoSensorApp: Sendable, Hashable, Identifiable {
    public var id: String { app }
    public let app: String
    public let nombre: String
    public let sesiones: Int
    public let tiempoTotal: TimeInterval
    public let ultima: Date
    public let deMadrugada: Int
}

public struct AccesosDia: Sendable, Hashable, Identifiable {
    public var id: Date { dia }
    /// Inicio del día en hora local.
    public let dia: Date
    public let accesos: Int
}

/// Una categoría de sensor con sus apps y sus días.
public struct ResumenCategoria: Sendable, Hashable, Identifiable {
    public var id: String { categoria.clave }
    public let categoria: Categoria
    public let sesiones: Int
    public let tiempoTotal: TimeInterval
    public let deMadrugada: Int
    /// Ordenadas por tiempo y, a igualdad, por veces.
    public let apps: [UsoSensorApp]
    /// Un valor por cada día del periodo, ceros incluidos.
    public let porDia: [AccesosDia]
}

/// Una celda de la matriz día × categoría. Solo existen las celdas con accesos.
public struct CeldaMatriz: Sendable, Hashable, Identifiable {
    public var id: String { "\(dia.timeIntervalSince1970)|\(categoria.clave)" }
    public let dia: Date
    public let categoria: Categoria
    public let accesos: Int
}

/// Conexiones hechas desde una página web (`context`).
public struct ActividadWeb: Sendable, Hashable, Identifiable {
    public var id: String { contexto }
    public let contexto: String
    public let apps: [String]
    public let dominios: [String]
    public let dominiosRastreo: Int
    public let veces: Int
}

/// Dominios que comparten dominio registrable.
public struct GrupoDominios: Sendable, Hashable, Identifiable {
    public var id: String { registrable }
    public let registrable: String
    public let dominios: [DominioAnalizado]
    public let veces: Int
    public let esRastreo: Bool
    public let apps: Int
}

/// Todo lo que las pantallas enseñan de un informe. Se calcula al abrirlo y no se guarda.
public struct Analisis: Sendable {
    public let informe: Informe
    public let totales: Totales
    /// Orden: más dominios registrables de rastreo, luego más accesos, luego nombre.
    public let apps: [AppAnalizada]
    /// Orden: más veces.
    public let dominios: [DominioAnalizado]
    /// Orden cronológico.
    public let sesiones: [Sesion]
    /// Solo las categorías presentes, de más a menos accesos.
    public let categorias: [ResumenCategoria]
    public let matrizSensores: [CeldaMatriz]
    /// Inicio de cada día del periodo, en hora local (como mucho los últimos 31).
    public let dias: [Date]
    public let webs: [ActividadWeb]
    public let hallazgos: [Hallazgo]
    /// El mayor `veces` de un punto de reguero: fija el radio máximo.
    public let vecesMaximasPorRegistrable: Int

    private let indiceApps: [String: Int]
    private let indiceDominios: [String: Int]

    init(informe: Informe, totales: Totales, apps: [AppAnalizada], dominios: [DominioAnalizado],
         sesiones: [Sesion], categorias: [ResumenCategoria], matrizSensores: [CeldaMatriz],
         dias: [Date], webs: [ActividadWeb], hallazgos: [Hallazgo]) {
        self.informe = informe
        self.totales = totales
        self.apps = apps
        self.dominios = dominios
        self.sesiones = sesiones
        self.categorias = categorias
        self.matrizSensores = matrizSensores
        self.dias = dias
        self.webs = webs
        self.hallazgos = hallazgos
        self.vecesMaximasPorRegistrable = apps.flatMap(\.reguero).map(\.veces).max() ?? 0
        self.indiceApps = Dictionary(uniqueKeysWithValues: apps.enumerated().map { ($1.id, $0) })
        self.indiceDominios = Dictionary(
            uniqueKeysWithValues: dominios.enumerated().map { ($1.dominio, $0) })
    }

    public func app(_ id: String) -> AppAnalizada? { indiceApps[id].map { apps[$0] } }

    /// Busca por nombre de dominio (se normaliza a minúsculas y sin punto final).
    public func dominio(_ nombre: String) -> DominioAnalizado? {
        var clave = nombre.lowercased()
        while clave.hasSuffix(".") { clave.removeLast() }
        return indiceDominios[clave].map { dominios[$0] }
    }

    /// Los dominios de una app, de más a menos veces.
    public func dominios(de app: String) -> [DominioAnalizado] {
        self.app(app)?.dominios.compactMap { dominio($0) } ?? []
    }

    /// Los dominios agrupados por dominio registrable, de más a menos veces.
    public func grupos() -> [GrupoDominios] {
        Dictionary(grouping: dominios, by: \.registrable).map { registrable, lista in
            GrupoDominios(registrable: registrable, dominios: lista,
                          veces: lista.reduce(0) { $0 + $1.vecesTotales },
                          esRastreo: lista.contains(where: \.esRastreo),
                          apps: Set(lista.flatMap { $0.porApp.keys }).count)
        }
        .sorted { ($1.veces, $0.registrable) < ($0.veces, $1.registrable) }
    }
}

/// Convierte un informe en su análisis.
public enum Analizador {
    static let maximoDias = 31

    public static func analizar(_ informe: Informe, clasificador: Clasificador,
                                nombres: NombresApps,
                                calendario: Calendar = .current) -> Analisis {
        let sesiones = Sesiones.emparejar(informe.lectura.accesos)

        // Dominios.
        struct Acumulado {
            var dueno = ""
            var apple = false
            var tipos = Set<Int>()
            var porApp: [String: UsoDominio] = [:]
            var contextos = Set<String>()
            var extras: [String: Set<String>] = [:]
        }
        var acumulados: [String: Acumulado] = [:]
        var webs: [String: (apps: Set<String>, dominios: Set<String>, veces: Int)] = [:]
        for r in informe.lectura.red {
            let nombre = clasificador.normalizar(r.dominio)
            guard !nombre.isEmpty else { continue }
            var a = acumulados[nombre] ?? Acumulado()
            if a.dueno.isEmpty { a.dueno = r.dueno }
            if let tipo = r.tipoApple { a.tipos.insert(tipo) }
            if r.tipoApple == 1 { a.apple = true }
            let deUsuario = r.iniciadaPor == .usuario ? r.veces : 0
            if var uso = a.porApp[r.app] {
                uso.veces += r.veces
                uso.vecesUsuario += deUsuario
                uso.primera = min(uso.primera, r.primera)
                uso.ultima = max(uso.ultima, r.ultima)
                a.porApp[r.app] = uso
            } else {
                a.porApp[r.app] = UsoDominio(veces: r.veces, primera: r.primera, ultima: r.ultima,
                                             vecesUsuario: deUsuario)
            }
            if !r.contexto.isEmpty {
                a.contextos.insert(r.contexto)
                var w = webs[r.contexto] ?? ([], [], 0)
                w.apps.insert(r.app)
                w.dominios.insert(nombre)
                w.veces += r.veces
                webs[r.contexto] = w
            }
            for (clave, valor) in r.extras { a.extras[clave, default: []].insert(valor) }
            acumulados[nombre] = a
        }

        var dominios: [DominioAnalizado] = acumulados.map { nombre, a in
            let senales = clasificador.senales(dominio: nombre, marcadoPorApple: a.apple)
            return DominioAnalizado(
                dominio: nombre, registrable: clasificador.registrable(nombre), dueno: a.dueno,
                senales: senales, esRastreo: senales.contains(where: \.cuentaComoRastreo),
                marcadoPorApple: a.apple, tiposApple: a.tipos.sorted(), porApp: a.porApp, contextos: a.contextos.sorted(),
                vecesTotales: a.porApp.values.reduce(0) { $0 + $1.veces },
                primera: a.porApp.values.map(\.primera).min() ?? informe.desde,
                ultima: a.porApp.values.map(\.ultima).max() ?? informe.hasta,
                extras: a.extras.mapValues { $0.sorted() },
                catalogo: clasificador.entradaCatalogo(nombre))
        }
        dominios.sort { ($1.vecesTotales, $0.dominio) < ($0.vecesTotales, $1.dominio) }
        let porNombre = Dictionary(uniqueKeysWithValues: dominios.map { ($0.dominio, $0) })

        // Apps.
        var sesionesPorApp: [String: [Sesion]] = [:]
        for s in sesiones { sesionesPorApp[s.app, default: []].append(s) }
        var dominiosPorApp: [String: [(String, Int)]] = [:]
        for d in dominios {
            for (app, uso) in d.porApp { dominiosPorApp[app, default: []].append((d.dominio, uso.veces)) }
        }
        let ids = Set(sesionesPorApp.keys).union(dominiosPorApp.keys)
        var apps: [AppAnalizada] = ids.map { id in
            let propias = sesionesPorApp[id] ?? []
            let sensores = Dictionary(grouping: propias, by: \.categoria).map { categoria, lista in
                UsoSensor(categoria: categoria, sesiones: lista.count,
                          tiempoTotal: lista.reduce(0) { $0 + max(0, $1.duracion ?? 0) },
                          ultima: lista.map(\.momento).max() ?? informe.hasta,
                          deMadrugada: lista.filter { $0.esDeMadrugada(calendario) }.count)
            }
            .sorted { ($1.sesiones, $0.categoria) < ($0.sesiones, $1.categoria) }
            let contactados = (dominiosPorApp[id] ?? []).sorted { ($1.1, $0.0) < ($0.1, $1.0) }
            var porRegistrable: [String: (veces: Int, rastreo: Bool)] = [:]
            var rastreo = 0
            for (nombre, veces) in contactados {
                guard let d = porNombre[nombre] else { continue }
                if d.esRastreo { rastreo += 1 }
                var p = porRegistrable[d.registrable] ?? (0, false)
                p.veces += veces
                p.rastreo = p.rastreo || d.esRastreo
                porRegistrable[d.registrable] = p
            }
            let reguero = porRegistrable
                .map { PuntoReguero(registrable: $0.key, veces: $0.value.veces, esRastreo: $0.value.rastreo) }
                .sorted { ($1.veces, $0.registrable) < ($0.veces, $1.registrable) }
            return AppAnalizada(id: id, nombre: nombres.nombre(id), sesiones: propias,
                                sensores: sensores, dominios: contactados.map(\.0),
                                dominiosRastreo: rastreo, reguero: reguero,
                                vecesRed: contactados.reduce(0) { $0 + $1.1 })
        }
        apps.sort {
            let r0 = $0.registrablesRastreo, r1 = $1.registrablesRastreo
            if r0 != r1 { return r0 > r1 }
            if $0.sesiones.count != $1.sesiones.count { return $0.sesiones.count > $1.sesiones.count }
            let a = $0.nombre.lowercased(), b = $1.nombre.lowercased()
            return a != b ? a < b : $0.id < $1.id
        }

        // Días del periodo.
        var dias: [Date] = []
        let ultimoDia = calendario.startOfDay(for: informe.hasta)
        var dia = calendario.startOfDay(for: informe.desde)
        if let tope = calendario.date(byAdding: .day, value: -(maximoDias - 1), to: ultimoDia), dia < tope {
            dia = tope
        }
        while dia <= ultimoDia, dias.count < maximoDias {
            dias.append(dia)
            guard let siguiente = calendario.date(byAdding: .day, value: 1, to: dia) else { break }
            dia = siguiente
        }

        // Categorías y matriz.
        var matriz: [Date: [Categoria: Int]] = [:]
        for s in sesiones {
            matriz[calendario.startOfDay(for: s.momento), default: [:]][s.categoria, default: 0] += 1
        }
        let celdas = matriz.flatMap { dia, porCategoria in
            porCategoria.map { CeldaMatriz(dia: dia, categoria: $0.key, accesos: $0.value) }
        }
        .sorted { ($0.dia, $0.categoria) < ($1.dia, $1.categoria) }

        let categorias = Dictionary(grouping: sesiones, by: \.categoria).map { categoria, lista in
            let porApp = Dictionary(grouping: lista, by: \.app).map { app, suyas in
                UsoSensorApp(app: app, nombre: nombres.nombre(app), sesiones: suyas.count,
                             tiempoTotal: suyas.reduce(0) { $0 + max(0, $1.duracion ?? 0) },
                             ultima: suyas.map(\.momento).max() ?? informe.hasta,
                             deMadrugada: suyas.filter { $0.esDeMadrugada(calendario) }.count)
            }
            .sorted {
                if $0.tiempoTotal != $1.tiempoTotal { return $0.tiempoTotal > $1.tiempoTotal }
                return ($1.sesiones, $0.app) < ($0.sesiones, $1.app)
            }
            return ResumenCategoria(
                categoria: categoria, sesiones: lista.count,
                tiempoTotal: porApp.reduce(0) { $0 + $1.tiempoTotal },
                deMadrugada: porApp.reduce(0) { $0 + $1.deMadrugada }, apps: porApp,
                porDia: dias.map { AccesosDia(dia: $0, accesos: matriz[$0]?[categoria] ?? 0) })
        }
        .sorted { ($1.sesiones, $0.categoria) < ($0.sesiones, $1.categoria) }

        let actividadWeb = webs.map { contexto, w in
            ActividadWeb(contexto: contexto, apps: w.apps.sorted(), dominios: w.dominios.sorted(),
                         dominiosRastreo: w.dominios.filter { porNombre[$0]?.esRastreo == true }.count,
                         veces: w.veces)
        }
        .sorted { ($1.veces, $0.contexto) < ($0.veces, $1.contexto) }

        var rastreoPorRegistrable: [String: Bool] = [:]
        for d in dominios {
            rastreoPorRegistrable[d.registrable] = (rastreoPorRegistrable[d.registrable] ?? false) || d.esRastreo
        }
        let totales = Totales(apps: apps.count, accesos: sesiones.count, dominios: dominios.count,
                              dominiosRastreo: dominios.filter(\.esRastreo).count,
                              registrables: rastreoPorRegistrable.count,
                              registrablesRastreo: rastreoPorRegistrable.values.filter { $0 }.count)
        return Analisis(informe: informe, totales: totales, apps: apps, dominios: dominios,
                        sesiones: sesiones, categorias: categorias, matrizSensores: celdas,
                        dias: dias, webs: actividadWeb,
                        hallazgos: Hallazgos.calcular(apps: apps, dominios: dominios,
                                                      calendario: calendario))
    }
}
