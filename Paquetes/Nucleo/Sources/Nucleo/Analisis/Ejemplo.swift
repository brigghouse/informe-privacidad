import Foundation

/// El informe de ejemplo que viene con la app. Es sintético: 14 apps ficticias `com.example.*`.
public enum Ejemplo {
    public static let nombreFichero = "Ejemplo.ndjson"
    /// El ejemplo se generó con horas de Madrid en noviembre (UTC+1).
    static let zonaDeOrigen = TimeZone(secondsFromGMT: 3600)!

    /// El fichero `.ndjson` dentro del paquete, tal como se generó (fechas de noviembre de 2026).
    public static var url: URL? { Recursos.url("Ejemplo", "ndjson") }

    /// El ejemplo sin desplazar las fechas.
    public static func lectura() throws -> ResultadoLectura {
        try LectorNDJSON().leer(datos: try Recursos.datos("Ejemplo", "ndjson"))
    }

    /// El ejemplo con las fechas movidas para que su último día sea ayer, conservando la hora del
    /// reloj (lo que pasó a las 03:10 sigue pasando a las 03:10 en la zona del dispositivo).
    public static func informe(ahora: Date = Date(), calendario: Calendar = .current) throws -> Informe {
        let lectura = desplazar(try lectura(), ahora: ahora, calendario: calendario)
        return Informe(lectura: lectura, nombreFichero: nombreFichero, esEjemplo: true,
                       importado: ahora, versionListas: Fuentes.versionListas)
    }

    static func desplazar(_ lectura: ResultadoLectura, ahora: Date, calendario: Calendar) -> ResultadoLectura {
        guard let periodo = lectura.periodo else { return lectura }
        var origen = Calendar(identifier: .gregorian)
        origen.timeZone = zonaDeOrigen
        let ultimoDia = origen.startOfDay(for: periodo.hasta)
        let hoy = calendario.startOfDay(for: ahora)
        var cache: [Date: Date] = [:]

        func mover(_ fecha: Date) -> Date {
            let diaOrigen = origen.startOfDay(for: fecha)
            let diaDestino: Date
            if let guardado = cache[diaOrigen] {
                diaDestino = guardado
            } else {
                let atras = Int((ultimoDia.timeIntervalSince(diaOrigen) / 86_400).rounded())
                diaDestino = calendario.date(byAdding: .day, value: -1 - atras, to: hoy) ?? hoy
                cache[diaOrigen] = diaDestino
            }
            // Mediodía como ancla evita los saltos de un cambio de hora a medianoche.
            let segundos = fecha.timeIntervalSince(diaOrigen)
            var c = calendario.dateComponents([.year, .month, .day], from: diaDestino)
            c.hour = Int(segundos) / 3600
            c.minute = Int(segundos) % 3600 / 60
            c.second = Int(segundos) % 60
            let base = calendario.date(from: c) ?? diaDestino.addingTimeInterval(segundos)
            return base.addingTimeInterval(segundos - segundos.rounded(.down))
        }

        var movida = lectura
        for i in movida.accesos.indices { movida.accesos[i].fecha = mover(movida.accesos[i].fecha) }
        for i in movida.red.indices {
            movida.red[i].primera = mover(movida.red[i].primera)
            movida.red[i].ultima = mover(movida.red[i].ultima)
        }
        return movida
    }
}
