import Foundation

/// Motor en memoria con un informe inventado. No lee ficheros ni guarda nada: sirve para las
/// vistas previas y como respaldo si los datos empaquetados del paquete Nucleo no se pueden cargar.
actor MotorDeMuestra: MotorInformes {
    private var guardados: [InformeVista] = []

    func indice() async -> [EntradaIndice] {
        guardados.map(MotorDeMuestra.entrada)
    }

    func cargar(_ id: UUID) async throws -> InformeVista {
        guard let informe = guardados.first(where: { $0.id == id }) else { throw ErrorImportacion.noEsInforme }
        return informe
    }

    func importar(
        _ fichero: URL, ahora: Date,
        progreso: @escaping @Sendable (Int64, Int64) -> Void
    ) async throws -> InformeVista {
        throw ErrorImportacion.noEsInforme
    }

    func importarEjemplo(ahora: Date) async throws -> InformeVista {
        let informe = MotorDeMuestra.ejemplo(ahora: ahora)
        guardados.insert(informe, at: 0)
        return informe
    }

    func borrar(_ id: UUID) async {
        guardados.removeAll { $0.id == id }
    }

    func borrarTodo() async {
        guardados = []
    }

    func comparar(_ nuevo: UUID, con anterior: UUID) async throws -> ComparacionVista {
        let a = try await cargar(nuevo)
        let b = try await cargar(anterior)
        let idsAntes = Set(b.apps.map(\.id))
        return ComparacionVista(
            nuevo: MotorDeMuestra.entrada(a), anterior: MotorDeMuestra.entrada(b),
            appsNuevas: a.apps.map(\.id).filter { !idsAntes.contains($0) },
            rastreoNuevo: [], sensoresNuevos: []
        )
    }

    func exportar(_ id: UUID, alias: [String: String]) async throws -> [FicheroExportado] {
        []
    }

    func fuentes() async -> [FuenteDatos] {
        []
    }

    private static func entrada(_ informe: InformeVista) -> EntradaIndice {
        EntradaIndice(
            id: informe.id, importado: informe.importado, desde: informe.desde, hasta: informe.hasta,
            apps: informe.apps.count, esEjemplo: informe.esEjemplo, nombreFichero: informe.nombreFichero
        )
    }

    // MARK: Informe inventado

    private struct Sensor {
        let categoria: CategoriaVista
        let veces: Int
        let segundos: TimeInterval
    }

    private struct Molde {
        let id: String
        let nombre: String
        let rastreo: [String]
        let neutros: [String]
        let sensores: [Sensor]
    }

    private struct Ficha {
        let empresa: String
        let servicio: String
        let categoria: CategoriaEmpresaVista
        let apple: Bool
    }

    private static let catalogo: [String: Ficha] = [
        "app-measurement.com": Ficha(empresa: "Google", servicio: "Firebase Analytics", categoria: .analitica, apple: true),
        "doubleclick.net": Ficha(empresa: "Google", servicio: "DoubleClick", categoria: .publicidad, apple: true),
        "googleadservices.com": Ficha(empresa: "Google", servicio: "Google Ads", categoria: .publicidad, apple: true),
        "facebook.com": Ficha(empresa: "Meta", servicio: "Facebook SDK", categoria: .publicidad, apple: true),
        "appsflyer.com": Ficha(empresa: "AppsFlyer", servicio: "AppsFlyer", categoria: .atribucion, apple: false),
        "adjust.com": Ficha(empresa: "Adjust", servicio: "Adjust", categoria: .atribucion, apple: false),
        "branch.io": Ficha(empresa: "Branch", servicio: "Branch", categoria: .atribucion, apple: false),
        "amplitude.com": Ficha(empresa: "Amplitude", servicio: "Amplitude", categoria: .analitica, apple: false),
        "applovin.com": Ficha(empresa: "AppLovin", servicio: "AppLovin", categoria: .publicidad, apple: true),
        "unity3d.com": Ficha(empresa: "Unity", servicio: "Unity Ads", categoria: .publicidad, apple: false),
        "icloud.com": Ficha(empresa: "Apple", servicio: "iCloud", categoria: .apple, apple: false),
        "cloudfront.net": Ficha(empresa: "Amazon", servicio: "CloudFront", categoria: .infraestructura, apple: false),
        "sentry.io": Ficha(empresa: "Sentry", servicio: "Sentry", categoria: .fallos, apple: false)
    ]

    private static let moldes: [Molde] = [
        Molde(
            id: "com.example.linterna", nombre: "Linterna Lux",
            rastreo: ["app-measurement.com", "doubleclick.net", "googleadservices.com", "facebook.com",
                      "appsflyer.com", "adjust.com", "branch.io", "amplitude.com", "applovin.com"],
            neutros: ["linternalux.example", "cloudfront.net", "icloud.com", "sentry.io", "luxcdn.example"],
            sensores: [Sensor(categoria: .camara, veces: 6, segundos: 40), Sensor(categoria: .ubicacion, veces: 9, segundos: 20)]
        ),
        Molde(
            id: "com.example.mapas", nombre: "Mapas Vía",
            rastreo: ["app-measurement.com", "amplitude.com"],
            neutros: ["mapasvia.example", "cloudfront.net", "icloud.com"],
            sensores: [Sensor(categoria: .ubicacion, veces: 80, segundos: 300)]
        ),
        Molde(
            id: "com.example.juego", nombre: "Juego Bloques",
            rastreo: ["app-measurement.com", "doubleclick.net", "applovin.com", "unity3d.com", "appsflyer.com"],
            neutros: ["juegobloques.example", "cloudfront.net"],
            sensores: []
        ),
        Molde(
            id: "com.example.mensajes", nombre: "Mensajes Hola",
            rastreo: ["app-measurement.com"],
            neutros: ["mensajeshola.example", "icloud.com"],
            sensores: [
                Sensor(categoria: .contactos, veces: 12, segundos: 5), Sensor(categoria: .microfono, veces: 7, segundos: 90),
                Sensor(categoria: .camara, veces: 5, segundos: 60), Sensor(categoria: .fotos, veces: 8, segundos: 15)
            ]
        ),
        Molde(
            id: "com.example.videollamadas", nombre: "Videollamadas Sala",
            rastreo: ["amplitude.com"],
            neutros: ["sala.example", "cloudfront.net"],
            sensores: [
                Sensor(categoria: .camara, veces: 4, segundos: 1_500), Sensor(categoria: .microfono, veces: 4, segundos: 2_700),
                Sensor(categoria: .grabacionPantalla, veces: 1, segundos: 600)
            ]
        ),
        Molde(
            id: "com.example.musica", nombre: "Música Onda",
            rastreo: ["app-measurement.com", "branch.io", "facebook.com"],
            neutros: ["musicaonda.example"],
            sensores: [Sensor(categoria: .multimedia, veces: 14, segundos: 30)]
        ),
        Molde(
            id: "com.example.notas", nombre: "Notas Claras",
            rastreo: [],
            neutros: ["notasclaras.example", "icloud.com", "sentry.io"],
            sensores: [Sensor(categoria: .microfono, veces: 2, segundos: 2_700)]
        )
    ]

    /// Informe de siete días que acaba ayer. Determinista: no usa el azar.
    static func ejemplo(ahora: Date) -> InformeVista {
        let calendario = Calendar.current
        let hoy = calendario.startOfDay(for: ahora)
        let hasta = hoy.addingTimeInterval(-60)
        let desde = calendario.date(byAdding: .day, value: -7, to: hoy) ?? hoy
        var numero = 0
        var usos: [String: [UsoDominioVista]] = [:]
        var apps: [AppVista] = []
        for (posicion, molde) in moldes.enumerated() {
            var sesiones: [SesionVista] = []
            for sensor in molde.sensores {
                for i in 0..<sensor.veces {
                    numero += 1
                    let dia = (i * 3 + posicion) % 7
                    // La primera sesión de micrófono de cada app cae de madrugada.
                    let hora = (sensor.categoria == .microfono && i == 0) ? 1 : 8 + (i * 5 + posicion * 2) % 14
                    let inicio = desde.addingTimeInterval(
                        Double(dia) * 86_400 + Double(hora) * 3_600 + Double(i % 50) * 60
                    )
                    sesiones.append(
                        SesionVista(
                            id: numero, app: molde.id, categoria: sensor.categoria, inicio: inicio,
                            fin: inicio.addingTimeInterval(sensor.segundos),
                            emisor: sensor.categoria == .grabacionPantalla ? molde.id : nil
                        )
                    )
                }
            }
            var puntos: [PuntoReguero] = []
            var nombres: [UsoDominioVista] = []
            let todos = molde.rastreo + molde.neutros
            for (i, dominio) in todos.enumerated() {
                let veces = max(3, 240 / (i + 1) - posicion * 4)
                let uso = UsoDominioVista(
                    app: molde.id, veces: veces,
                    primera: desde.addingTimeInterval(Double(i) * 1_800),
                    ultima: hasta.addingTimeInterval(-Double(i) * 900)
                )
                usos[dominio, default: []].append(uso)
                nombres.append(UsoDominioVista(app: dominio, veces: veces, primera: uso.primera, ultima: uso.ultima))
                puntos.append(PuntoReguero(veces: veces, esRastreo: i < molde.rastreo.count))
            }
            apps.append(
                AppVista(
                    id: molde.id, nombreDeducido: molde.nombre, sesiones: sesiones,
                    dominios: nombres.sorted { $0.veces > $1.veces }.map(\.app),
                    dominiosRastreo: molde.rastreo.count,
                    reguero: puntos.sorted { $0.veces > $1.veces }
                )
            )
        }
        var dominios: [DominioVista] = []
        for (nombre, porApp) in usos {
            var senales: [SenalVista] = []
            let ficha = catalogo[nombre]
            if let ficha {
                if ficha.apple { senales.append(.apple) }
                if ficha.categoria == .analitica || ficha.categoria == .atribucion { senales.append(.listaRastreo) }
                if ficha.categoria == .publicidad { senales.append(.listaPublicidad) }
                senales.append(.catalogo(empresa: ficha.empresa, servicio: ficha.servicio, categoria: ficha.categoria))
            }
            dominios.append(
                DominioVista(
                    registrable: nombre,
                    subdominios: ficha == nil ? ["api." + nombre] : ["www." + nombre, "api." + nombre],
                    senales: senales, senaladoPorApple: ficha?.apple ?? false,
                    dueno: ficha?.empresa ?? "",
                    porApp: porApp.sorted { $0.veces > $1.veces },
                    contextos: nombre == "doubleclick.net" ? ["noticias.example"] : [],
                    bruto: [ParBruto(clave: "domainType", valor: (ficha?.apple ?? false) ? "1" : "2")]
                )
            )
        }
        dominios.sort { $0.veces != $1.veces ? $0.veces > $1.veces : $0.registrable < $1.registrable }
        apps.sort {
            $0.dominiosRastreo != $1.dominiosRastreo ? $0.dominiosRastreo > $1.dominiosRastreo : $0.accesos > $1.accesos
        }
        let hallazgos = [
            HallazgoVista(id: 1, regla: .masRastreo, app: "com.example.linterna", categoria: nil, dominio: nil, valor: 9, detalle: []),
            HallazgoVista(id: 2, regla: .madrugada, app: "com.example.notas", categoria: .microfono, dominio: nil, valor: 1, detalle: []),
            HallazgoVista(id: 3, regla: .muchaUbicacion, app: "com.example.mapas", categoria: .ubicacion, dominio: nil, valor: 80, detalle: []),
            HallazgoVista(id: 4, regla: .sesionLarga, app: "com.example.notas", categoria: .microfono, dominio: nil, valor: 2_700, detalle: []),
            HallazgoVista(id: 5, regla: .dominioComun, app: nil, categoria: nil, dominio: "app-measurement.com", valor: 5, detalle: []),
            HallazgoVista(id: 6, regla: .sinRastreo, app: nil, categoria: nil, dominio: nil, valor: 1, detalle: ["com.example.notas"])
        ]
        return InformeVista(
            id: UUID(), importado: ahora, nombreFichero: "Ejemplo.ndjson", esEjemplo: true,
            desde: desde, hasta: hasta, lineasIlegibles: 0,
            apps: apps, dominios: dominios, hallazgos: hallazgos, versionListas: "2026-12-25"
        )
    }
}
