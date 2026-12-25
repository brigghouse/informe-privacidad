import Foundation

/// Lector propio de fechas ISO 8601. `ISO8601DateFormatter` no acepta a la vez fechas con y sin
/// fracción de segundo y es lento para cientos de miles de líneas.
///
/// Acepta `2021-08-06T15:46:13.532-07:00`, `2021-06-06T16:15:59Z`, desplazamientos `+0200` y `+02`,
/// cualquier número de decimales y, si no hay zona, supone UTC.
public enum FechaISO {
    public static func interpretar(_ texto: String) -> Date? {
        var copia = texto
        return copia.withUTF8 { interpretar(bytes: $0) }
    }

    static func interpretar(bytes b: UnsafeBufferPointer<UInt8>) -> Date? {
        let n = b.count
        var i = 0

        func numero(_ digitos: Int) -> Int? {
            guard i + digitos <= n else { return nil }
            var v = 0
            for k in 0..<digitos {
                let c = b[i + k]
                guard c >= 48, c <= 57 else { return nil }
                v = v * 10 + Int(c - 48)
            }
            i += digitos
            return v
        }
        func salta(_ c: UInt8) -> Bool {
            guard i < n, b[i] == c else { return false }
            i += 1
            return true
        }

        while i < n, b[i] == 32 { i += 1 }
        guard let ano = numero(4), salta(45), let mes = numero(2), salta(45), let dia = numero(2),
              i < n, b[i] == 84 || b[i] == 116 || b[i] == 32
        else { return nil }
        i += 1
        guard let hora = numero(2), salta(58), let minuto = numero(2) else { return nil }
        var segundo = 0
        if salta(58) {
            guard let s = numero(2) else { return nil }
            segundo = s
        }
        var fraccion = 0.0
        if i < n, b[i] == 46 || b[i] == 44 {
            i += 1
            var escala = 0.1
            var alguno = false
            while i < n, b[i] >= 48, b[i] <= 57 {
                fraccion += Double(b[i] - 48) * escala
                escala /= 10
                i += 1
                alguno = true
            }
            guard alguno else { return nil }
        }
        var desplazamiento = 0
        if i < n {
            let c = b[i]
            if c == 90 || c == 122 {
                i += 1
            } else if c == 43 || c == 45 {
                i += 1
                guard let hh = numero(2) else { return nil }
                var mm = 0
                if i < n {
                    _ = salta(58)
                    guard let m = numero(2) else { return nil }
                    mm = m
                }
                guard hh <= 23, mm <= 59 else { return nil }
                desplazamiento = (hh * 3600 + mm * 60) * (c == 45 ? -1 : 1)
            }
        }
        while i < n, b[i] == 32 { i += 1 }
        guard i == n, (1...12).contains(mes), (1...31).contains(dia), hora <= 23, minuto <= 59,
              segundo <= 60
        else { return nil }

        // Días desde 1970-01-01 en el calendario gregoriano (algoritmo «days from civil»).
        let a = mes <= 2 ? ano - 1 : ano
        let era = (a >= 0 ? a : a - 399) / 400
        let anoDeEra = a - era * 400
        let diaDelAno = (153 * (mes + (mes > 2 ? -3 : 9)) + 2) / 5 + dia - 1
        let diaDeEra = anoDeEra * 365 + anoDeEra / 4 - anoDeEra / 100 + diaDelAno
        let dias = era * 146_097 + diaDeEra - 719_468
        let segundos = dias * 86_400 + hora * 3600 + minuto * 60 + segundo - desplazamiento
        return Date(timeIntervalSince1970: Double(segundos) + fraccion)
    }
}
