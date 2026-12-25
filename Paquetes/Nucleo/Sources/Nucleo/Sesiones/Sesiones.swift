import Foundation

/// Qué se sabe de los extremos de una sesión.
public enum ClaseSesion: String, Sendable, Codable, Hashable {
    /// Tiene inicio y fin.
    case intervalo
    /// Tiene inicio pero el informe no registra el cierre. Duración desconocida.
    case sinCierre
    /// Un momento suelto: un registro `event`, o un fin sin inicio.
    case instante
}

/// Parte de una sesión que cae dentro de un solo día, en horas del día (0 a 24).
public struct TramoSesion: Sendable, Hashable {
    /// Inicio del día, en el calendario con que se pidió.
    public let dia: Date
    public let horaInicio: Double
    public let horaFin: Double
}

/// Un uso de un sensor o dato por una app: el par inicio–fin de un mismo `identifier`.
public struct Sesion: Sendable, Codable, Hashable, Identifiable {
    public var id: String
    public var app: String
    public var categoria: Categoria
    public var inicio: Date?
    public var fin: Date?
    public var emisor: String?
    public var clase: ClaseSesion

    public init(id: String, app: String, categoria: Categoria, inicio: Date?, fin: Date?,
                emisor: String? = nil, clase: ClaseSesion) {
        self.id = id
        self.app = app
        self.categoria = categoria
        self.inicio = inicio
        self.fin = fin
        self.emisor = emisor
        self.clase = clase
    }

    /// Segundos entre inicio y fin; `nil` si falta un extremo.
    public var duracion: TimeInterval? {
        guard let inicio, let fin else { return nil }
        return fin.timeIntervalSince(inicio)
    }

    /// El momento que sitúa la sesión en el tiempo: su inicio o, si no lo hay, su fin.
    public var momento: Date { inicio ?? fin ?? .distantPast }

    /// `true` si alguna parte de la sesión cae entre las 00:00 y las 06:00 de la hora local.
    public func esDeMadrugada(_ calendario: Calendar) -> Bool {
        let desde = momento
        let hasta = max(desde, fin ?? desde)
        if calendario.component(.hour, from: desde) < Sesiones.finDeMadrugada { return true }
        guard hasta > desde else { return false }
        if calendario.component(.hour, from: hasta) < Sesiones.finDeMadrugada {
            // Acabar a las 00:00:00 en punto no cuenta como madrugada.
            return hasta > calendario.startOfDay(for: hasta)
        }
        // Empieza y acaba fuera de la madrugada: solo la toca si pasa por una medianoche.
        return calendario.startOfDay(for: hasta) > desde
    }

    /// La sesión partida en medianoche: un tramo por día que toca. Los instantes y las sesiones
    /// sin cierre dan un tramo de duración cero.
    public func tramosPorDia(_ calendario: Calendar) -> [TramoSesion] {
        let desde = momento
        let hasta = max(desde, fin ?? desde)
        var tramos: [TramoSesion] = []
        var cursor = desde
        while tramos.count < 400 {
            let dia = calendario.startOfDay(for: cursor)
            guard let siguiente = calendario.date(byAdding: .day, value: 1, to: dia) else { break }
            let finTramo = min(hasta, siguiente)
            // Hora de reloj, no fracción del día: un día con cambio de hora dura 23 o 25 horas.
            func hora(_ fecha: Date) -> Double {
                if fecha >= siguiente { return 24 }
                let c = calendario.dateComponents([.hour, .minute, .second], from: fecha)
                return Double(c.hour ?? 0) + Double(c.minute ?? 0) / 60 + Double(c.second ?? 0) / 3600
            }
            tramos.append(TramoSesion(dia: dia, horaInicio: hora(cursor), horaFin: hora(finTramo)))
            if hasta <= siguiente { break }
            cursor = siguiente
        }
        return tramos
    }
}

/// Empareja los registros de acceso en sesiones.
public enum Sesiones {
    /// La madrugada va de las 00:00 a esta hora (sin incluirla), en hora local.
    public static let finDeMadrugada = 6

    /// Une inicio y fin por `identifier`.
    ///
    /// - Inicio sin fin: `.sinCierre`, duración desconocida.
    /// - Fin sin inicio: `.instante` (solo tiene `fin`).
    /// - `event`: `.instante` con inicio y fin iguales.
    /// - Registros repetidos del mismo intervalo: se queda con el inicio más antiguo y el fin más
    ///   reciente. El orden en el fichero no importa; si las fechas vienen cruzadas (fin anterior
    ///   al inicio), se intercambian.
    ///
    /// Devuelve las sesiones en orden cronológico.
    public static func emparejar(_ accesos: [RegistroAcceso]) -> [Sesion] {
        struct Clave: Hashable {
            let id: String
            let app: String
            let categoria: Categoria
        }
        struct Par {
            var inicio: Date?
            var fin: Date?
            var emisor: String?
            var orden: Int
        }
        var pares: [Clave: Par] = [:]
        var instantes: [Sesion] = []
        var vistos = Set<RegistroAcceso>()

        for (indice, registro) in accesos.enumerated() {
            if registro.clase == .instante {
                guard vistos.insert(registro).inserted else { continue }
                instantes.append(Sesion(id: "\(registro.idIntervalo)#\(indice)", app: registro.app,
                                        categoria: registro.categoria, inicio: registro.fecha,
                                        fin: registro.fecha, emisor: registro.emisor,
                                        clase: .instante))
                continue
            }
            let clave = Clave(id: registro.idIntervalo, app: registro.app,
                              categoria: registro.categoria)
            var par = pares[clave] ?? Par(orden: indice)
            if registro.clase == .inicio {
                par.inicio = min(par.inicio ?? registro.fecha, registro.fecha)
            } else {
                par.fin = max(par.fin ?? registro.fecha, registro.fecha)
            }
            par.emisor = par.emisor ?? registro.emisor
            pares[clave] = par
        }

        var sesiones = instantes
        sesiones.reserveCapacity(instantes.count + pares.count)
        for (clave, par) in pares {
            let id = "\(clave.id)|\(clave.app)|\(clave.categoria.crudo)"
            switch (par.inicio, par.fin) {
            case let (inicio?, fin?):
                sesiones.append(Sesion(id: id, app: clave.app, categoria: clave.categoria,
                                       inicio: min(inicio, fin), fin: max(inicio, fin),
                                       emisor: par.emisor, clase: .intervalo))
            case let (inicio?, nil):
                sesiones.append(Sesion(id: id, app: clave.app, categoria: clave.categoria,
                                       inicio: inicio, fin: nil, emisor: par.emisor,
                                       clase: .sinCierre))
            case let (nil, fin?):
                sesiones.append(Sesion(id: id, app: clave.app, categoria: clave.categoria,
                                       inicio: nil, fin: fin, emisor: par.emisor,
                                       clase: .instante))
            case (nil, nil):
                break
            }
        }
        sesiones.sort { ($0.momento, $0.id) < ($1.momento, $1.id) }
        return sesiones
    }
}
