import Foundation
import Nucleo

/// Adaptador del paquete Nucleo: lee, guarda, analiza y exporta con él, y traduce sus resultados
/// a los valores que consumen las pantallas. Todo corre fuera del actor principal.
actor MotorNucleo: MotorInformes {
    private let almacen: AlmacenFicheros
    private var clasificador: Clasificador?
    private var analizados: [UUID: Analisis] = [:]

    init(almacen: AlmacenFicheros) {
        self.almacen = almacen
    }

    /// El motor de la app: informes en `Application Support/Informes`.
    static func porDefecto() throws -> MotorNucleo {
        let motor = MotorNucleo(almacen: try AlmacenFicheros.porDefecto())
        borrarTemporales()
        return motor
    }

    private static var carpetaDeExportacion: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("Exportacion", isDirectory: true)
    }

    /// Las exportaciones y las copias de una importación interrumpida llevan los mismos dominios
    /// que los informes: no se dejan en la carpeta temporal.
    private static func borrarTemporales() {
        let gestor = FileManager.default
        try? gestor.removeItem(at: carpetaDeExportacion)
        let sueltos = (try? gestor.contentsOfDirectory(at: gestor.temporaryDirectory, includingPropertiesForKeys: nil)) ?? []
        for fichero in sueltos where fichero.pathExtension == "ndjson"
            && UUID(uuidString: fichero.deletingPathExtension().lastPathComponent) != nil {
            try? gestor.removeItem(at: fichero)
        }
    }

    // MARK: Protocolo

    func indice() async -> [EntradaIndice] {
        almacen.listar().map(MotorNucleo.entrada)
    }

    func cargar(_ id: UUID) async throws -> InformeVista {
        MotorNucleo.vista(try analisis(id))
    }

    func importar(
        _ fichero: URL, ahora: Date,
        progreso: @escaping @Sendable (Int64, Int64) -> Void
    ) async throws -> InformeVista {
        let conAmbito = fichero.startAccessingSecurityScopedResource()
        defer {
            if conAmbito { fichero.stopAccessingSecurityScopedResource() }
            // «Abrir en Reguero» deja una copia en Documents/Inbox: no se conserva.
            if fichero.path.contains("/Inbox/") { try? FileManager.default.removeItem(at: fichero) }
            CopiaTemporal.borrar(fichero)
        }
        let gestor = FileManager.default
        if let bytes = (try? fichero.resourceValues(forKeys: [.fileSizeKey]))?.fileSize,
           Int64(bytes) > LectorNDJSON.limitePorDefecto {
            throw ErrorImportacion.demasiadoGrande
        }
        // Se lee una copia temporal: el original puede estar en iCloud o en otra app.
        let temporal = gestor.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".ndjson")
        do {
            try gestor.copyItem(at: fichero, to: temporal)
        } catch let error as CocoaError where error.code == .fileWriteOutOfSpace {
            throw ErrorImportacion.interno
        } catch {
            throw ErrorImportacion.sinPermiso
        }
        defer { try? gestor.removeItem(at: temporal) }

        let lectura: ResultadoLectura
        do {
            lectura = try await LectorNDJSON().leer(url: temporal) { avance in
                progreso(avance.bytesLeidos, avance.bytesTotales)
            }
        } catch let error as ErrorLectura {
            switch error {
            case .sinPermiso: throw ErrorImportacion.sinPermiso
            case .demasiadoGrande: throw ErrorImportacion.demasiadoGrande
            case .vacio: throw ErrorImportacion.vacio
            case .noEsInforme: throw ErrorImportacion.noEsInforme
            case .cancelado: throw CancellationError()
            }
        }
        try Task.checkCancellation()
        let informe = Informe(
            lectura: lectura, nombreFichero: fichero.lastPathComponent, esEjemplo: false,
            importado: ahora, versionListas: Fuentes.versionListas
        )
        // Guardar es lo último: si se cancela durante el análisis, no queda en el historial un
        // informe que el usuario canceló.
        let vista = MotorNucleo.vista(try analizar(informe))
        try Task.checkCancellation()
        try almacen.guardar(informe)
        return vista
    }

    func importarEjemplo(ahora: Date) async throws -> InformeVista {
        let informe = try Ejemplo.informe(ahora: ahora, calendario: .current)
        try almacen.guardar(informe)
        return MotorNucleo.vista(try analizar(informe))
    }

    func borrar(_ id: UUID) async {
        try? almacen.borrar(id)
        analizados[id] = nil
    }

    func borrarTodo() async {
        try? almacen.borrarTodo()
        MotorNucleo.borrarTemporales()
        analizados = [:]
    }

    func comparar(_ nuevo: UUID, con anterior: UUID) async throws -> ComparacionVista {
        let actual = try analisis(nuevo)
        let previo = try analisis(anterior)
        let cambios = Comparador.comparar(actual: actual, anterior: previo)
        return ComparacionVista(
            nuevo: MotorNucleo.entrada(actual.informe.resumen),
            anterior: MotorNucleo.entrada(previo.informe.resumen),
            appsNuevas: cambios.appsNuevas,
            rastreoNuevo: cambios.rastreoNuevo
                .map { CambioPorApp(app: $0.key, elementos: $0.value) }
                .sorted { $0.app < $1.app },
            sensoresNuevos: cambios.sensoresNuevos
                .map { SensoresNuevos(app: $0.key, categorias: $0.value.map(MotorNucleo.categoria)) }
                .sorted { $0.app < $1.app }
        )
    }

    func exportar(_ id: UUID, alias: [String: String]) async throws -> [FicheroExportado] {
        let informe = try almacen.cargar(id)
        let conNombres = Analizador.analizar(
            informe, clasificador: try clasificadorListo(),
            nombres: NombresApps.empaquetado(alias: alias, idioma: MotorNucleo.idioma), calendario: .current
        )
        let carpeta = MotorNucleo.carpetaDeExportacion
        try? FileManager.default.removeItem(at: carpeta)
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        let partes: [(FormatoExportacion, String, String)] = [
            (.resumenMarkdown, "reguero-resumen.md", Exportador.markdown(conNombres, idioma: MotorNucleo.idioma, calendario: .current)),
            (.dominiosCSV, "reguero-dominios.csv", Exportador.csvDominios(conNombres)),
            (.accesosCSV, "reguero-accesos.csv", Exportador.csvAccesos(conNombres, calendario: .current))
        ]
        var ficheros: [FicheroExportado] = []
        for (formato, nombre, texto) in partes {
            let datos = Data(texto.utf8)
            let direccion = carpeta.appendingPathComponent(nombre)
            try datos.write(to: direccion, options: [.atomic, .completeFileProtection])
            ficheros.append(FicheroExportado(formato: formato, direccion: direccion, bytes: Int64(datos.count)))
        }
        return ficheros
    }

    func fuentes() async -> [FuenteDatos] {
        Fuentes.todas()
            .filter { $0.id != "apple" }
            .map {
                FuenteDatos(
                    nombre: $0.nombre, licencia: $0.licencia, fecha: $0.fecha,
                    dominios: $0.entradas > 0 ? $0.entradas : nil, direccion: $0.url,
                    atribucion: $0.atribucion, direccionLicencia: $0.urlLicencia
                )
            }
    }

    /// El idioma en que se está viendo la app.
    private static var idioma: Idioma {
        Bundle.main.preferredLocalizations.first?.hasPrefix("es") == true ? .es : .en
    }

    // MARK: Análisis

    /// Las listas (unos 100.000 dominios) se leen la primera vez que hacen falta.
    private func clasificadorListo() throws -> Clasificador {
        if let clasificador { return clasificador }
        let nuevo = try Clasificador.empaquetado()
        clasificador = nuevo
        return nuevo
    }

    private func analizar(_ informe: Informe) throws -> Analisis {
        let resultado = Analizador.analizar(
            informe, clasificador: try clasificadorListo(),
            nombres: NombresApps.empaquetado(idioma: MotorNucleo.idioma), calendario: .current
        )
        // Solo se conservan los dos últimos análisis: el activo y el que se compara con él.
        if analizados.count >= 2 { analizados = [:] }
        analizados[informe.id] = resultado
        return resultado
    }

    private func analisis(_ id: UUID) throws -> Analisis {
        if let guardado = analizados[id] { return guardado }
        return try analizar(try almacen.cargar(id))
    }

    // MARK: Traducción a los valores de las pantallas

    private static func entrada(_ resumen: ResumenInforme) -> EntradaIndice {
        EntradaIndice(
            id: resumen.id, importado: resumen.importado, desde: resumen.desde, hasta: resumen.hasta,
            apps: resumen.apps, esEjemplo: resumen.esEjemplo, nombreFichero: resumen.nombreFichero
        )
    }

    static func categoria(_ categoria: Categoria) -> CategoriaVista {
        switch categoria {
        case .camara: return .camara
        case .contactos: return .contactos
        case .ubicacion: return .ubicacion
        case .multimedia: return .multimedia
        case .microfono: return .microfono
        case .fotos: return .fotos
        case .grabacionPantalla: return .grabacionPantalla
        case .otra(let valor): return .otra(valor)
        }
    }

    private static func categoria(clave: String) -> CategoriaVista? {
        if let conocida = Categoria.conocidas.first(where: { $0.clave == clave }) {
            return categoria(conocida)
        }
        if clave.hasPrefix("otra.") { return .otra(String(clave.dropFirst(5))) }
        return nil
    }

    /// El catálogo describe algunos servicios en español; los nombres de producto no se traducen.
    private static func nombreDeServicio(_ servicio: String) -> String {
        let clave = "servicio." + servicio
        let traducido = L(clave)
        return traducido == clave ? servicio : traducido
    }

    private static func senal(_ senal: Senal) -> SenalVista {
        switch senal {
        case .apple: return .apple
        case .listaRastreo: return .listaRastreo
        case .listaPublicidad: return .listaPublicidad
        case .catalogo(let empresa, let servicio, let categoria):
            return .catalogo(
                empresa: empresa, servicio: nombreDeServicio(servicio),
                categoria: CategoriaEmpresaVista(rawValue: categoria.rawValue) ?? .otros
            )
        }
    }

    static func vista(_ analisis: Analisis) -> InformeVista {
        let calendario = Calendar.current
        var numero = 0

        // Dominios agrupados por dominio registrable, de más a menos veces.
        let dominios: [DominioVista] = analisis.grupos().map { grupo in
            var senales: [SenalVista] = []
            var usos: [String: UsoDominioVista] = [:]
            var contextos: Set<String> = []
            var bruto: [String: Set<String>] = [:]
            var dueno = ""
            var apple = false
            var tipos: Set<Int> = []
            var hosts: [SenalVista: [String]] = [:]
            for dominio in grupo.dominios {
                for cruda in dominio.senales {
                    let traducida = senal(cruda)
                    if hosts[traducida] == nil { senales.append(traducida) }
                    hosts[traducida, default: []].append(dominio.dominio)
                }
                for (app, uso) in dominio.porApp {
                    if let previo = usos[app] {
                        usos[app] = UsoDominioVista(
                            app: app, veces: previo.veces + uso.veces,
                            primera: min(previo.primera, uso.primera), ultima: max(previo.ultima, uso.ultima)
                        )
                    } else {
                        usos[app] = UsoDominioVista(app: app, veces: uso.veces, primera: uso.primera, ultima: uso.ultima)
                    }
                }
                contextos.formUnion(dominio.contextos.filter { !$0.isEmpty })
                for (clave, valores) in dominio.extras {
                    bruto[clave, default: []].formUnion(valores)
                }
                if dueno.isEmpty { dueno = dominio.dueno }
                apple = apple || dominio.marcadoPorApple
                tipos.formUnion(dominio.tiposApple)
            }
            senales = ordenadas(senales)
            var pares: [ParBruto] = []
            if !tipos.isEmpty {
                pares.append(ParBruto(clave: "domainType", valor: tipos.sorted().map(String.init).joined(separator: ", ")))
            }
            pares += bruto.keys.sorted().map { clave in
                ParBruto(clave: clave, valor: (bruto[clave] ?? []).sorted().joined(separator: ", "))
            }
            return DominioVista(
                registrable: grupo.registrable,
                subdominios: grupo.dominios.map(\.dominio).sorted(),
                senales: senales, senaladoPorApple: apple, dueno: dueno,
                porApp: usos.values.sorted { $0.veces != $1.veces ? $0.veces > $1.veces : $0.app < $1.app },
                contextos: contextos.sorted(), bruto: pares, hostsPorSenal: hosts.mapValues { $0.sorted() }
            )
        }
        .sorted { $0.veces != $1.veces ? $0.veces > $1.veces : $0.registrable < $1.registrable }

        let apps: [AppVista] = analisis.apps.map { app in
            let sesiones: [SesionVista] = app.sesiones.map { sesion in
                numero += 1
                return SesionVista(
                    id: numero, app: sesion.app, categoria: categoria(sesion.categoria),
                    inicio: sesion.inicio, fin: sesion.fin, emisor: sesion.emisor,
                    esInstante: sesion.clase == .instante,
                    tocaMadrugada: sesion.esDeMadrugada(calendario)
                )
            }
            // Las señales son las de los hosts que contactó esta app, no las del grupo entero: que
            // otra app hable con `analytics.google.com` no dice nada de quien usa `maps.google.com`.
            var senales: [String: [SenalVista]] = [:]
            for dominio in analisis.dominios(de: app.id) {
                var suyas = senales[dominio.registrable] ?? []
                for cruda in dominio.senales {
                    let traducida = senal(cruda)
                    if !suyas.contains(traducida) { suyas.append(traducida) }
                }
                senales[dominio.registrable] = suyas
            }
            return AppVista(
                id: app.id, nombreDeducido: app.nombre, sesiones: sesiones, usos: UsoSensorVista.contar(sesiones),
                dominios: app.reguero.map(\.registrable),
                dominiosRastreo: app.registrablesRastreo,
                senales: senales.mapValues(ordenadas)
            )
        }

        var hallazgos: [HallazgoVista] = []
        for hallazgo in analisis.hallazgos {
            let posicion = hallazgos.count + 1
            switch hallazgo.regla {
            case .masRastreo:
                hallazgos.append(HallazgoVista(
                    id: posicion, regla: .masRastreo, app: hallazgo.app, categoria: nil, dominio: nil,
                    valor: hallazgo.valor, detalle: hallazgo.detalle
                ))
            case .sensorDeMadrugada:
                hallazgos.append(HallazgoVista(
                    id: posicion, regla: .madrugada, app: hallazgo.app,
                    categoria: hallazgo.detalle.first.flatMap { categoria(clave: $0) }, dominio: nil,
                    valor: hallazgo.valor, detalle: hallazgo.detalle
                ))
            case .muchaUbicacion:
                hallazgos.append(HallazgoVista(
                    id: posicion, regla: .muchaUbicacion, app: hallazgo.app, categoria: .ubicacion, dominio: nil,
                    valor: hallazgo.valor, detalle: hallazgo.detalle
                ))
            case .sesionLarga:
                hallazgos.append(HallazgoVista(
                    id: posicion, regla: .sesionLarga, app: hallazgo.app,
                    categoria: hallazgo.detalle.first.flatMap { categoria(clave: $0) }, dominio: nil,
                    valor: hallazgo.valor, detalle: hallazgo.detalle
                ))
            case .rastreadorComun:
                hallazgos.append(HallazgoVista(
                    id: posicion, regla: .dominioComun, app: nil, categoria: nil,
                    dominio: hallazgo.detalle.first, valor: hallazgo.valor, detalle: hallazgo.detalle
                ))
            case .appsSinRastreo:
                hallazgos.append(HallazgoVista(
                    id: posicion, regla: .sinRastreo, app: nil, categoria: nil, dominio: nil,
                    valor: hallazgo.valor, detalle: hallazgo.detalle
                ))
            }
        }

        let informe = analisis.informe
        return InformeVista(
            id: informe.id, importado: informe.importado, nombreFichero: informe.nombreFichero,
            esEjemplo: informe.esEjemplo, desde: informe.desde, hasta: informe.hasta,
            lineasIlegibles: informe.lectura.lineasIlegibles + informe.lectura.registrosNoReconocidos,
            apps: apps, dominios: dominios, hallazgos: hallazgos,
            // Las señales salen de las listas de esta versión, no de las del día en que se importó.
            versionListas: Fuentes.versionListas,
            accesosPorDia: InformeVista.contarPorDia(apps)
        )
    }

    private static func ordenadas(_ senales: [SenalVista]) -> [SenalVista] {
        let orden = ["apple", "rastreo", "publicidad", "catalogo"]
        return orden.flatMap { clave in senales.filter { $0.clave == clave } }
    }
}
