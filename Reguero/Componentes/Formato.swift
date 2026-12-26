import Foundation

/// Formatos de fecha, duración y listas que comparten las pantallas.
enum Formato {
    static var calendario: Calendar { Calendar.current }

    /// «2–8 nov 2026», en el idioma del dispositivo.
    static func periodo(_ desde: Date, _ hasta: Date) -> String {
        let f = DateIntervalFormatter()
        f.dateTemplate = "dMMMy"
        return f.string(from: desde, to: hasta)
    }

    /// «2–8 nov», para filas estrechas.
    static func periodoCorto(_ desde: Date, _ hasta: Date) -> String {
        let f = DateIntervalFormatter()
        f.dateTemplate = "dMMM"
        return f.string(from: desde, to: hasta)
    }

    /// «24 dic».
    static func diaCorto(_ fecha: Date) -> String {
        fecha.formatted(.dateTime.day().month(.abbreviated))
    }

    /// «sábado, 23:40».
    static func diaYHora(_ fecha: Date) -> String {
        fecha.formatted(.dateTime.weekday(.wide).hour().minute())
    }

    /// «sáb 7 nov, 23:40».
    static func fechaYHora(_ fecha: Date) -> String {
        fecha.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
    }

    static func hora(_ fecha: Date) -> String {
        fecha.formatted(.dateTime.hour().minute())
    }

    /// «jueves 5».
    static func diaLargo(_ fecha: Date) -> String {
        fecha.formatted(.dateTime.weekday(.wide).day())
    }

    /// «jueves, 24 dic».
    static func diaConMes(_ fecha: Date) -> String {
        fecha.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))
    }

    /// Rótulo del eje de días: «jue» en una semana; con más días o letra grande, el número.
    static func diaDeEje(_ fecha: Date, semana: Bool, corto: Bool) -> String {
        guard semana else { return String(calendario.component(.day, from: fecha)) }
        return fecha.formatted(.dateTime.weekday(corto ? .narrow : .abbreviated))
    }

    /// Cada cuántos días se rotula un eje: todos hasta diez; con más, los rótulos se pisarían.
    static func pasoDeEje(_ dias: Int) -> Int { dias <= 10 ? 1 : (dias + 6) / 7 }

    /// «J 5»: inicial del día y número, sin repetir en un periodo de dos semanas.
    static func diaEje(_ fecha: Date) -> String {
        let inicial = fecha.formatted(.dateTime.weekday(.narrow)).uppercased()
        return "\(inicial) \(calendario.component(.day, from: fecha))"
    }

    /// «45 s», «38 min», «2 h 10 min».
    static func duracion(_ segundos: TimeInterval) -> String {
        let total = Int(segundos.rounded())
        if total < 60 { return L("duracion.s", max(total, 0).formatted()) }
        let minutos = total / 60
        if minutos < 60 { return L("duracion.min", minutos.formatted()) }
        let horas = minutos / 60
        let resto = minutos % 60
        if resto == 0 { return L("duracion.h", horas.formatted()) }
        return L("duracion.h.min", horas.formatted(), resto.formatted())
    }

    static func lista(_ elementos: [String]) -> String {
        ListFormatter.localizedString(byJoining: elementos)
    }

    static func bytes(_ cantidad: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: cantidad, countStyle: .file)
    }

    static func inicioDelDia(_ fecha: Date) -> Date {
        calendario.startOfDay(for: fecha)
    }

    /// `startOfDay` para muchas fechas seguidas: solo consulta el calendario al cambiar de día.
    struct CacheDeDias {
        private var dia = Date.distantFuture
        private var siguiente = Date.distantFuture

        mutating func inicio(de fecha: Date) -> Date {
            if fecha >= dia && fecha < siguiente { return dia }
            dia = Formato.inicioDelDia(fecha)
            siguiente = Formato.calendario.date(byAdding: .day, value: 1, to: dia) ?? dia
            return dia
        }
    }

    /// Hora del día como número decimal (23,5 = 23:30).
    static func horaDecimal(_ fecha: Date) -> Double {
        let c = calendario.dateComponents([.hour, .minute, .second], from: fecha)
        return Double(c.hour ?? 0) + Double(c.minute ?? 0) / 60 + Double(c.second ?? 0) / 3600
    }

    /// Madrugada: de 00:00 a 06:00, hora local.
    static func esMadrugada(_ fecha: Date) -> Bool {
        calendario.component(.hour, from: fecha) < 6
    }

    /// Los días naturales entre dos fechas, ambos incluidos. Como mucho los 31 últimos: un
    /// registro suelto con una fecha antigua no debe sacar del gráfico los días recientes.
    static func dias(desde: Date, hasta: Date) -> [Date] {
        var resultado: [Date] = []
        var dia = inicioDelDia(desde)
        let fin = inicioDelDia(hasta)
        if let tope = calendario.date(byAdding: .day, value: -30, to: fin), dia < tope { dia = tope }
        while dia <= fin && resultado.count < 31 {
            resultado.append(dia)
            guard let siguiente = calendario.date(byAdding: .day, value: 1, to: dia) else { break }
            dia = siguiente
        }
        return resultado
    }
}

extension String {
    /// «analítica» → «Analítica», sin tocar el resto.
    var capitalizadaLaPrimera: String { prefix(1).uppercased() + dropFirst() }
}
