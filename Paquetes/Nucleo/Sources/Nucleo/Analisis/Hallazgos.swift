import Foundation

/// Las reglas fijas de «Lo más llamativo». Los textos los pone la interfaz y son siempre
/// condicionales («puede ser normal si…»).
public enum ReglaHallazgo: String, Sendable, Codable, CaseIterable, Hashable {
    /// H1. La app con más dominios de rastreo, si tiene 3 o más.
    /// Cuenta dominios registrables, como la interfaz.
    /// `app`: la app. `valor`: cuántos. `detalle`: esos dominios, de más a menos veces.
    case masRastreo
    /// H2. Una app usó un sensor de madrugada (00:00–06:00, hora local). Un hallazgo por app.
    /// `valor`: cuántas sesiones. `detalle`: claves de las categorías (`Categoria.clave`).
    case sensorDeMadrugada
    /// H3. Una app con 50 accesos a la ubicación o más. `valor`: cuántos. `detalle`: vacío.
    case muchaUbicacion
    /// H4. Una sesión de micrófono o cámara de más de 30 minutos. Un hallazgo por app y categoría,
    /// con la sesión más larga. `valor`: segundos. `detalle`: [clave de la categoría].
    case sesionLarga
    /// H5. Un dominio de rastreo (agrupado por dominio registrable) contactado por 5 apps o más.
    /// `app`: nil. `valor`: cuántas apps. `detalle`: [dominio registrable] + ids de las apps.
    case rastreadorComun
    /// H6. Apps con actividad de red y ningún dominio de rastreo (dato positivo).
    /// `app`: nil. `valor`: cuántas. `detalle`: sus ids.
    case appsSinRastreo
}

public struct Hallazgo: Sendable, Hashable, Identifiable, Codable {
    public var id: String { "\(regla.rawValue)|\(app ?? "")|\(detalle.first ?? "")" }
    public let regla: ReglaHallazgo
    public let app: String?
    public let valor: Double
    public let detalle: [String]

    public init(regla: ReglaHallazgo, app: String?, valor: Double, detalle: [String]) {
        self.regla = regla
        self.app = app
        self.valor = valor
        self.detalle = detalle
    }
}

/// Umbrales de las reglas.
public enum Umbrales {
    public static let dominiosRastreoMinimos = 3
    public static let accesosUbicacion = 50
    public static let sesionLarga: TimeInterval = 30 * 60
    public static let appsPorRastreador = 5
}

enum Hallazgos {
    /// Devuelve los hallazgos en el orden de las reglas (H1…H6) y, dentro de cada una, de mayor a
    /// menor valor.
    static func calcular(apps: [AppAnalizada], dominios: [DominioAnalizado],
                         calendario: Calendar) -> [Hallazgo] {
        var lista: [Hallazgo] = []
        // H1: `apps` ya viene ordenada por dominios de rastreo.
        if let primera = apps.first, primera.registrablesRastreo >= Umbrales.dominiosRastreoMinimos {
            lista.append(Hallazgo(regla: .masRastreo, app: primera.id,
                                  valor: Double(primera.registrablesRastreo),
                                  detalle: primera.reguero.filter(\.esRastreo).map(\.registrable)))
        }

        // H2.
        var madrugada: [Hallazgo] = []
        for app in apps {
            let nocturnos = app.sensores.filter { $0.deMadrugada > 0 }
            guard !nocturnos.isEmpty else { continue }
            madrugada.append(Hallazgo(regla: .sensorDeMadrugada, app: app.id,
                                      valor: Double(nocturnos.reduce(0) { $0 + $1.deMadrugada }),
                                      detalle: nocturnos.map(\.categoria).sorted().map(\.clave)))
        }
        lista += ordenados(madrugada)

        // H3.
        lista += ordenados(apps.compactMap { app in
            guard let uso = app.sensores.first(where: { $0.categoria == .ubicacion }),
                  uso.sesiones >= Umbrales.accesosUbicacion else { return nil }
            return Hallazgo(regla: .muchaUbicacion, app: app.id, valor: Double(uso.sesiones), detalle: [])
        })

        // H4.
        var largas: [Hallazgo] = []
        for app in apps {
            for categoria in [Categoria.microfono, .camara] {
                let maxima = app.sesiones.filter { $0.categoria == categoria }
                    .compactMap(\.duracion).max() ?? 0
                if maxima > Umbrales.sesionLarga {
                    largas.append(Hallazgo(regla: .sesionLarga, app: app.id, valor: maxima,
                                           detalle: [categoria.clave]))
                }
            }
        }
        lista += ordenados(largas)

        // H5.
        var appsPorRegistrable: [String: Set<String>] = [:]
        for d in dominios where d.esRastreo {
            appsPorRegistrable[d.registrable, default: []].formUnion(d.porApp.keys)
        }
        lista += ordenados(appsPorRegistrable.compactMap { registrable, suyas in
            guard suyas.count >= Umbrales.appsPorRastreador else { return nil }
            return Hallazgo(regla: .rastreadorComun, app: nil, valor: Double(suyas.count),
                            detalle: [registrable] + suyas.sorted())
        })

        // H6.
        let limpias = apps.filter { !$0.dominios.isEmpty && $0.dominiosRastreo == 0 }.map(\.id).sorted()
        if !limpias.isEmpty {
            lista.append(Hallazgo(regla: .appsSinRastreo, app: nil, valor: Double(limpias.count),
                                  detalle: limpias))
        }
        return lista
    }

    private static func ordenados(_ hallazgos: [Hallazgo]) -> [Hallazgo] {
        hallazgos.sorted { ($1.valor, $0.id) < ($0.valor, $1.id) }
    }
}

/// Qué hay en un informe que no estaba en el anterior.
public struct Comparacion: Sendable, Codable, Equatable {
    /// Ids de apps que no aparecían en el informe anterior, ordenados.
    public var appsNuevas: [String]
    /// Por app presente en los dos informes: dominios registrables de rastreo que antes no contactaba.
    public var rastreoNuevo: [String: [String]]
    /// Por app presente en los dos informes: sensores que antes no usaba.
    public var sensoresNuevos: [String: [Categoria]]

    public init(appsNuevas: [String] = [], rastreoNuevo: [String: [String]] = [:],
                sensoresNuevos: [String: [Categoria]] = [:]) {
        self.appsNuevas = appsNuevas
        self.rastreoNuevo = rastreoNuevo
        self.sensoresNuevos = sensoresNuevos
    }

    public var sinCambios: Bool {
        appsNuevas.isEmpty && rastreoNuevo.isEmpty && sensoresNuevos.isEmpty
    }
}

public enum Comparador {
    /// Compara dos análisis. Las apps nuevas solo salen en `appsNuevas`: sus dominios y sensores
    /// no se repiten en las otras dos listas.
    public static func comparar(actual: Analisis, anterior: Analisis) -> Comparacion {
        var cambios = Comparacion()
        for app in actual.apps {
            guard let antes = anterior.app(app.id) else {
                cambios.appsNuevas.append(app.id)
                continue
            }
            // Por dominio registrable: muchos servicios cambian de nombre de host cada día.
            let vistos = Set(antes.reguero.filter(\.esRastreo).map(\.registrable))
            let nuevos = app.reguero.filter { $0.esRastreo && !vistos.contains($0.registrable) }
                .map(\.registrable).sorted()
            if !nuevos.isEmpty { cambios.rastreoNuevo[app.id] = nuevos }
            let usados = Set(antes.sensores.map(\.categoria))
            let sensores = app.sensores.map(\.categoria).filter { !usados.contains($0) }.sorted()
            if !sensores.isEmpty { cambios.sensoresNuevos[app.id] = sensores }
        }
        cambios.appsNuevas.sort()
        return cambios
    }
}
