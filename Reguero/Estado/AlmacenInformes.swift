import Foundation
import Observation

/// Estado de la app: informes guardados, informe activo, importación en curso y preferencias.
/// La lógica vive en el `MotorInformes`; aquí solo se coordina y se publica para las vistas.
@MainActor
@Observable
final class AlmacenInformes {
    enum Fase {
        case arrancando, lista
    }

    enum EstadoImportacion: Equatable {
        case leyendo(leidos: Int64, total: Int64)
        case error(ErrorImportacion)
    }

    private enum Clave {
        static let bienvenida = "bienvenidaVista"
        static let activo = "informeActivo"
        static let alias = "aliasApps"
    }

    private(set) var fase: Fase = .arrancando
    private(set) var indice: [EntradaIndice] = []
    private(set) var activo: InformeVista?
    private(set) var alias: [String: String] = [:]
    /// Importación en curso o su error; `nil` si no hay ninguna.
    private(set) var importacion: EstadoImportacion?
    /// Líneas que no se pudieron leer en la última importación (aviso no bloqueante).
    var avisoLineas: Int?
    /// Sube en uno con cada importación terminada o fallida: dispara la respuesta háptica.
    private(set) var importacionesBien = 0
    private(set) var importacionesMal = 0
    /// Sube al empezar una importación: cierra las hojas abiertas, que taparían el progreso.
    private(set) var importacionesIniciadas = 0
    private(set) var bienvenidaVista: Bool

    private let motor: any MotorInformes
    private let preferencias: UserDefaults
    private let relojFijo: Date?
    private let argumentos: [String]
    @ObservationIgnored private var tarea: Task<Void, Never>?

    init(
        motor: any MotorInformes,
        preferencias: UserDefaults = .standard,
        argumentos: [String] = AlmacenInformes.argumentosDePrueba
    ) {
        self.motor = motor
        self.preferencias = preferencias
        self.argumentos = argumentos
        self.relojFijo = AlmacenInformes.reloj(en: argumentos)
        if argumentos.contains("-reiniciar") {
            for clave in [Clave.bienvenida, Clave.activo, Clave.alias, "matriz.explicada"] {
                preferencias.removeObject(forKey: clave)
            }
        }
        self.bienvenidaVista = preferencias.bool(forKey: Clave.bienvenida)
        self.alias = (preferencias.dictionary(forKey: Clave.alias) as? [String: String]) ?? [:]
    }

    /// Vacíos en la app publicada: `-reiniciar` borra todos los informes.
    nonisolated static var argumentosDePrueba: [String] {
        #if DEBUG
        return ProcessInfo.processInfo.arguments
        #else
        return []
        #endif
    }

    /// «Ahora», o la fecha fijada con el argumento `-reloj <ISO 8601>` en las pruebas.
    var ahora: Date { relojFijo ?? Date() }

    private static func reloj(en argumentos: [String]) -> Date? {
        guard let posicion = argumentos.firstIndex(of: "-reloj"), posicion + 1 < argumentos.count else {
            return nil
        }
        return ISO8601DateFormatter().date(from: argumentos[posicion + 1])
    }

    /// Marca la bienvenida como vista (o la vuelve a mostrar) y lo recuerda.
    func marcarBienvenida(vista: Bool) {
        bienvenidaVista = vista
        preferencias.set(vista, forKey: Clave.bienvenida)
    }

    // MARK: Arranque

    /// Lee el índice y abre el informe activo. Solo en Debug atiende los argumentos de prueba:
    /// `-reiniciar` borra los datos y `-ejemplo` carga el ejemplo y salta la bienvenida.
    func arrancar() async {
        guard fase == .arrancando else { return }
        if argumentos.contains("-reiniciar") {
            await motor.borrarTodo()
        }
        indice = await motor.indice()
        if argumentos.contains("-ejemplo") {
            marcarBienvenida(vista: true)
            if let informe = try? await motor.importarEjemplo(ahora: ahora) {
                indice = await motor.indice()
                fijarActivo(informe)
            }
        } else {
            let guardado = preferencias.string(forKey: Clave.activo).flatMap(UUID.init(uuidString:))
            let candidato = indice.first { $0.id == guardado } ?? indice.first
            // Si «Abrir en Reguero» ya trajo un informe mientras se arrancaba, manda ese.
            if let candidato, let informe = try? await motor.cargar(candidato.id), activo == nil {
                fijarActivo(informe)
            }
        }
        fase = .lista
    }

    private func fijarActivo(_ informe: InformeVista?) {
        activo = informe
        if let informe {
            preferencias.set(informe.id.uuidString, forKey: Clave.activo)
        } else {
            preferencias.removeObject(forKey: Clave.activo)
        }
    }

    // MARK: Importación

    /// Importa un fichero elegido en Archivos o recibido con «Abrir en Reguero».
    func importar(_ fichero: URL) {
        tarea?.cancel()
        importacionesIniciadas += 1
        importacion = .leyendo(leidos: 0, total: 0)
        let motor = self.motor
        let momento = ahora
        // El aviso de progreso llega fuera del actor principal: salta a él para publicar el avance.
        let alAvanzar: @Sendable (Int64, Int64) -> Void = { [almacen = self] leidos, total in
            Task { @MainActor in
                almacen.actualizarProgreso(leidos: leidos, total: total)
            }
        }
        tarea = Task { [weak self] in
            do {
                let informe = try await motor.importar(fichero, ahora: momento, progreso: alAvanzar)
                if Task.isCancelled { return }
                await self?.terminarImportacion(informe)
            } catch let error as ErrorImportacion {
                if Task.isCancelled { return }
                self?.fallarImportacion(error)
            } catch {
                if Task.isCancelled || error is CancellationError { return }
                self?.fallarImportacion(.interno)
            }
        }
    }

    /// Carga el informe de ejemplo incluido en la app.
    func cargarEjemplo() {
        tarea?.cancel()
        importacionesIniciadas += 1
        importacion = .leyendo(leidos: 0, total: 0)
        let motor = self.motor
        let momento = ahora
        tarea = Task { [weak self] in
            do {
                let informe = try await motor.importarEjemplo(ahora: momento)
                if Task.isCancelled { return }
                await self?.terminarImportacion(informe)
            } catch {
                if Task.isCancelled { return }
                self?.fallarImportacion(.interno)
            }
        }
    }

    #if DEBUG
    /// Las pruebas de interfaz no pueden manejar el selector de Archivos: con `-importar <ruta>`
    /// se importa ese fichero al arrancar por el mismo camino que uno elegido a mano.
    func importarFicheroDePrueba() {
        guard let posicion = argumentos.firstIndex(of: "-importar"), posicion + 1 < argumentos.count else { return }
        marcarBienvenida(vista: true)
        importar(URL(fileURLWithPath: argumentos[posicion + 1]))
    }
    #endif

    func cancelarImportacion() {
        tarea?.cancel()
        tarea = nil
        importacion = nil
    }

    /// Cierra la pantalla de error de importación.
    func descartarError() {
        importacion = nil
    }

    private func actualizarProgreso(leidos: Int64, total: Int64) {
        guard case .leyendo = importacion else { return }
        importacion = .leyendo(leidos: leidos, total: total)
    }

    private func terminarImportacion(_ informe: InformeVista) async {
        indice = await motor.indice()
        fijarActivo(informe)
        avisoLineas = informe.lineasIlegibles > 0 ? informe.lineasIlegibles : nil
        importacion = nil
        importacionesBien += 1
    }

    private func fallarImportacion(_ error: ErrorImportacion) {
        importacion = .error(error)
        importacionesMal += 1
    }

    // MARK: Historial

    func activar(_ id: UUID) async {
        guard activo?.id != id, let informe = try? await motor.cargar(id) else { return }
        avisoLineas = nil
        fijarActivo(informe)
    }

    func borrar(_ id: UUID) async {
        await motor.borrar(id)
        indice = await motor.indice()
        if activo?.id == id {
            if let siguiente = indice.first, let informe = try? await motor.cargar(siguiente.id) {
                fijarActivo(informe)
            } else {
                fijarActivo(nil)
            }
        }
    }

    /// Borra los informes guardados y los nombres puestos a mano. Vuelve al inicio sin informes.
    func borrarTodo() async {
        tarea?.cancel()
        await motor.borrarTodo()
        // Se vuelve a leer: si algo no se pudo borrar, tiene que seguir a la vista.
        indice = await motor.indice()
        alias = [:]
        preferencias.removeObject(forKey: Clave.alias)
        avisoLineas = nil
        importacion = nil
        fijarActivo(nil)
    }

    /// El informe anterior al activo, si lo hay: el que acaba más tarde de los que acaban antes que
    /// él (a igualdad, el importado antes). Cuenta el periodo y no la fecha de importación, porque
    /// se puede importar un informe viejo después de uno nuevo. El ejemplo, que es inventado, no se
    /// mezcla con los informes del usuario.
    var anteriorAlActivo: EntradaIndice? {
        guard let activo else { return nil }
        return indice
            .filter {
                $0.id != activo.id && $0.esEjemplo == activo.esEjemplo
                    && ($0.hasta, $0.importado) < (activo.hasta, activo.importado)
            }
            .max { ($0.hasta, $0.importado) < ($1.hasta, $1.importado) }
    }

    func compararConAnterior() async -> ComparacionVista? {
        guard let activo, let anterior = anteriorAlActivo else { return nil }
        return try? await motor.comparar(activo.id, con: anterior.id)
    }

    func exportar() async -> [FicheroExportado] {
        guard let activo else { return [] }
        return (try? await motor.exportar(activo.id, alias: alias)) ?? []
    }

    func fuentes() async -> [FuenteDatos] {
        await motor.fuentes()
    }

    // MARK: Nombres de apps

    /// Nombre que se muestra: el alias del usuario o, si no hay, el deducido.
    func nombre(de app: AppVista) -> String {
        alias[app.id] ?? app.nombreDeducido
    }

    func nombre(deId id: String) -> String {
        if let puesto = alias[id] { return puesto }
        if let app = activo?.app(id) { return app.nombreDeducido }
        let ultimo = id.split(separator: ".").last.map(String.init) ?? id
        return ultimo.prefix(1).uppercased() + ultimo.dropFirst()
    }

    /// Guarda un alias local para una app; vacío lo quita.
    func renombrar(_ id: String, como nombre: String) {
        let limpio = nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        if limpio.isEmpty {
            alias[id] = nil
        } else {
            alias[id] = String(limpio.prefix(60))
        }
        preferencias.set(alias, forKey: Clave.alias)
    }
}
