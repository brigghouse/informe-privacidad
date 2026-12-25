import Foundation

/// Sufijos públicos (`com`, `co.uk`…) de la Public Suffix List, para saber cuál es el dominio
/// registrable de un nombre: `a.b.ejemplo.co.uk` → `ejemplo.co.uk`.
///
/// Solo se usa la sección ICANN de la lista. La sección privada (`github.io`, `cloudfront.net`…)
/// se deja fuera a propósito: así los subdominios de un mismo servicio se agrupan bajo el
/// servicio. Las reglas con caracteres no ASCII se ignoran: el informe trae los dominios en
/// punycode, y para ellos vale la regla por defecto (el último componente es el sufijo).
public struct SufijosPublicos: Sendable {
    private let reglas: Set<String>
    private let comodines: Set<String>
    private let excepciones: Set<String>

    /// Número de reglas cargadas.
    public var total: Int { reglas.count + comodines.count + excepciones.count }

    /// - Parameter texto: contenido de `public_suffix_list.dat`.
    public init(texto: String) {
        var reglas = Set<String>()
        var comodines = Set<String>()
        var excepciones = Set<String>()
        var dentro = !texto.contains("===BEGIN ICANN DOMAINS===")
        for lineaCruda in texto.split(whereSeparator: \.isNewline) {
            if lineaCruda.hasPrefix("//") {
                if lineaCruda.contains("===BEGIN ICANN DOMAINS===") { dentro = true }
                if lineaCruda.contains("===END ICANN DOMAINS===") { dentro = false }
                continue
            }
            guard dentro else { continue }
            // La regla acaba en el primer espacio.
            guard let regla = lineaCruda.split(whereSeparator: { $0 == " " || $0 == "\t" }).first,
                  regla.utf8.allSatisfy({ $0 < 128 })
            else { continue }
            let minusculas = regla.lowercased()
            if minusculas.hasPrefix("!") {
                excepciones.insert(String(minusculas.dropFirst()))
            } else if minusculas.hasPrefix("*.") {
                comodines.insert(String(minusculas.dropFirst(2)))
            } else {
                reglas.insert(minusculas)
            }
        }
        self.reglas = reglas
        self.comodines = comodines
        self.excepciones = excepciones
    }

    /// Dominio registrable de un nombre ya normalizado (minúsculas, sin punto final). Si el
    /// nombre es él mismo un sufijo público, o no tiene puntos, se devuelve tal cual.
    public func registrable(_ dominio: String) -> String {
        let etiquetas = dominio.split(separator: ".", omittingEmptySubsequences: false)
        guard etiquetas.count > 1, !etiquetas.contains(where: \.isEmpty) else { return dominio }

        func cola(_ desde: Int) -> String { etiquetas[desde...].joined(separator: ".") }

        // Índice de la primera etiqueta del sufijo público: se busca la regla más larga.
        var inicioSufijo = etiquetas.count - 1
        for i in 0..<etiquetas.count {
            let candidato = cola(i)
            if excepciones.contains(candidato) {
                inicioSufijo = i + 1
                break
            }
            if reglas.contains(candidato) {
                inicioSufijo = i
                break
            }
            if i + 1 < etiquetas.count, comodines.contains(cola(i + 1)) {
                inicioSufijo = i
                break
            }
        }
        return inicioSufijo == 0 ? dominio : cola(inicioSufijo - 1)
    }
}
