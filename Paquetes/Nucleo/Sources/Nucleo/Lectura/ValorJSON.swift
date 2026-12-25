import Foundation

/// Un valor JSON. El lector usa su propio analizador en vez de `JSONSerialization`: para cientos
/// de miles de líneas pequeñas es varias veces más rápido y no deja objetos de Foundation
/// acumulados en memoria.
indirect enum ValorJSON: Equatable {
    case texto(String)
    case numero(Double)
    case booleano(Bool)
    case nulo
    case objeto([String: ValorJSON])
    case lista([ValorJSON])

    var texto: String? {
        if case .texto(let valor) = self { return valor }
        return nil
    }

    var objeto: [String: ValorJSON]? {
        if case .objeto(let valor) = self { return valor }
        return nil
    }

    var booleano: Bool? {
        if case .booleano(let valor) = self { return valor }
        return nil
    }

    /// Entero a partir de un número o de un texto con un número.
    var entero: Int? {
        switch self {
        case .numero(let n) where n.isFinite && abs(n) < 9e15: return Int(n)
        case .texto(let t): return Int(t)
        default: return nil
        }
    }

    /// Representación compacta, con las claves ordenadas. Un texto suelto va sin comillas.
    var descripcion: String {
        if case .texto(let valor) = self { return valor }
        return serializado
    }

    private var serializado: String {
        switch self {
        case .texto(let valor):
            var salida = "\""
            for escalar in valor.unicodeScalars {
                switch escalar {
                case "\"": salida += "\\\""
                case "\\": salida += "\\\\"
                case "\n": salida += "\\n"
                case "\r": salida += "\\r"
                case "\t": salida += "\\t"
                default:
                    if escalar.value < 0x20 {
                        salida += String(format: "\\u%04x", escalar.value)
                    } else {
                        salida.unicodeScalars.append(escalar)
                    }
                }
            }
            return salida + "\""
        case .numero(let n):
            if n.isFinite, n == n.rounded(), abs(n) < 9e15 { return String(Int(n)) }
            return String(n)
        case .booleano(let b): return b ? "true" : "false"
        case .nulo: return "null"
        case .objeto(let pares):
            return "{" + pares.keys.sorted().map { clave in
                ValorJSON.texto(clave).serializado + ":" + (pares[clave] ?? .nulo).serializado
            }.joined(separator: ",") + "}"
        case .lista(let valores):
            return "[" + valores.map(\.serializado).joined(separator: ",") + "]"
        }
    }

    /// Analiza un documento JSON completo. Devuelve `nil` si no es JSON válido.
    static func analizar(_ bytes: UnsafeRawBufferPointer) -> ValorJSON? {
        var analizador = Analizador(b: bytes)
        analizador.blancos()
        guard let valor = analizador.valor(profundidad: 0) else { return nil }
        analizador.blancos()
        return analizador.i == bytes.count ? valor : nil
    }

    private struct Analizador {
        let b: UnsafeRawBufferPointer
        var i = 0
        static let profundidadMaxima = 64

        mutating func blancos() {
            while i < b.count, b[i] == 32 || b[i] == 9 || b[i] == 10 || b[i] == 13 { i += 1 }
        }

        mutating func valor(profundidad: Int) -> ValorJSON? {
            guard i < b.count, profundidad < Analizador.profundidadMaxima else { return nil }
            switch b[i] {
            case 123: return objeto(profundidad)
            case 91: return lista(profundidad)
            case 34: return cadena().map(ValorJSON.texto)
            case 116: return literal("true") ? .booleano(true) : nil
            case 102: return literal("false") ? .booleano(false) : nil
            case 110: return literal("null") ? .nulo : nil
            default: return numero()
            }
        }

        private mutating func literal(_ palabra: StaticString) -> Bool {
            let n = palabra.utf8CodeUnitCount
            guard i + n <= b.count else { return false }
            let iguales = palabra.withUTF8Buffer { letras in
                (0..<n).allSatisfy { letras[$0] == b[i + $0] }
            }
            if iguales { i += n }
            return iguales
        }

        private mutating func objeto(_ profundidad: Int) -> ValorJSON? {
            i += 1
            var pares: [String: ValorJSON] = [:]
            blancos()
            if i < b.count, b[i] == 125 {
                i += 1
                return .objeto(pares)
            }
            while true {
                blancos()
                guard i < b.count, b[i] == 34, let clave = cadena() else { return nil }
                blancos()
                guard i < b.count, b[i] == 58 else { return nil }
                i += 1
                blancos()
                guard let v = valor(profundidad: profundidad + 1) else { return nil }
                pares[clave] = v
                blancos()
                guard i < b.count else { return nil }
                if b[i] == 44 {
                    i += 1
                } else if b[i] == 125 {
                    i += 1
                    return .objeto(pares)
                } else {
                    return nil
                }
            }
        }

        private mutating func lista(_ profundidad: Int) -> ValorJSON? {
            i += 1
            var valores: [ValorJSON] = []
            blancos()
            if i < b.count, b[i] == 93 {
                i += 1
                return .lista(valores)
            }
            while true {
                blancos()
                guard let v = valor(profundidad: profundidad + 1) else { return nil }
                valores.append(v)
                blancos()
                guard i < b.count else { return nil }
                if b[i] == 44 {
                    i += 1
                } else if b[i] == 93 {
                    i += 1
                    return .lista(valores)
                } else {
                    return nil
                }
            }
        }

        private mutating func numero() -> ValorJSON? {
            let inicio = i
            while i < b.count {
                let c = b[i]
                guard (c >= 48 && c <= 57) || c == 45 || c == 43 || c == 46 || c == 101 || c == 69 else { break }
                i += 1
            }
            guard i > inicio, b[inicio] == 45 || (b[inicio] >= 48 && b[inicio] <= 57) else { return nil }
            // Camino rápido: enteros sin signo de hasta 15 cifras.
            if i - inicio <= 15 {
                var entero = 0
                var soloCifras = true
                for k in inicio..<i {
                    let c = b[k]
                    guard c >= 48, c <= 57 else {
                        soloCifras = false
                        break
                    }
                    entero = entero * 10 + Int(c - 48)
                }
                if soloCifras { return .numero(Double(entero)) }
            }
            let texto = String(decoding: UnsafeRawBufferPointer(rebasing: b[inicio..<i]), as: UTF8.self)
            return Double(texto).map(ValorJSON.numero)
        }

        /// Lee una cadena; `i` está en la comilla de apertura.
        private mutating func cadena() -> String? {
            i += 1
            let inicio = i
            // Camino rápido: sin barras invertidas.
            while i < b.count {
                let c = b[i]
                if c == 34 {
                    let texto = String(decoding: UnsafeRawBufferPointer(rebasing: b[inicio..<i]), as: UTF8.self)
                    i += 1
                    return texto
                }
                if c == 92 { break }
                if c < 0x20 { return nil }
                i += 1
            }
            guard i < b.count else { return nil }
            var bytes = [UInt8](UnsafeRawBufferPointer(rebasing: b[inicio..<i]))
            while i < b.count {
                let c = b[i]
                if c == 34 {
                    i += 1
                    return String(decoding: bytes, as: UTF8.self)
                }
                if c < 0x20 { return nil }
                if c != 92 {
                    bytes.append(c)
                    i += 1
                    continue
                }
                guard i + 1 < b.count else { return nil }
                i += 2
                switch b[i - 1] {
                case 34: bytes.append(34)
                case 92: bytes.append(92)
                case 47: bytes.append(47)
                case 98: bytes.append(8)
                case 102: bytes.append(12)
                case 110: bytes.append(10)
                case 114: bytes.append(13)
                case 116: bytes.append(9)
                case 117:
                    guard var codigo = hex4() else { return nil }
                    if (0xD800...0xDBFF).contains(codigo), i + 1 < b.count, b[i] == 92, b[i + 1] == 117 {
                        let vuelta = i
                        i += 2
                        if let bajo = hex4(), (0xDC00...0xDFFF).contains(bajo) {
                            codigo = 0x10000 + ((codigo - 0xD800) << 10) + (bajo - 0xDC00)
                        } else {
                            i = vuelta
                        }
                    }
                    let escalar = Unicode.Scalar(codigo) ?? "\u{FFFD}"
                    bytes.append(contentsOf: String(Character(escalar)).utf8)
                default: return nil
                }
            }
            return nil
        }

        private mutating func hex4() -> UInt32? {
            guard i + 4 <= b.count else { return nil }
            var valor: UInt32 = 0
            for k in 0..<4 {
                let c = b[i + k]
                let cifra: UInt32
                switch c {
                case 48...57: cifra = UInt32(c - 48)
                case 65...70: cifra = UInt32(c - 55)
                case 97...102: cifra = UInt32(c - 87)
                default: return nil
                }
                valor = valor << 4 | cifra
            }
            i += 4
            return valor
        }
    }
}
