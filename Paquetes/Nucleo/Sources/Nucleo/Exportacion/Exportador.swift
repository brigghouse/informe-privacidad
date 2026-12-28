import Foundation

/// Idioma del resumen exportado.
public enum Idioma: String, Sendable, CaseIterable {
    case es, en
}

/// Convierte un análisis en texto para compartir. Todo sale de datos que ya están en la app.
public enum Exportador {
    // MARK: CSV

    /// Una fila por dominio y app. Fechas en UTC, ISO 8601.
    public static func csvDominios(_ a: Analisis) -> String {
        var filas = [["dominio", "dominio_registrable", "app", "nombre_app", "veces",
                      "veces_iniciadas_por_usuario", "primera", "ultima", "rastreo", "senales",
                      "empresa", "servicio", "categoria", "dueno_segun_apple", "webs"]]
        for d in a.dominios {
            let senales = d.senales.map(\.clave).joined(separator: ";")
            for (app, uso) in d.appsOrdenadas {
                filas.append([
                    d.dominio, d.registrable, app, a.app(app)?.nombre ?? "", String(uso.veces),
                    String(uso.vecesUsuario), iso(uso.primera), iso(uso.ultima),
                    d.esRastreo ? "1" : "0", senales, d.catalogo?.empresa ?? "",
                    d.catalogo?.servicio ?? "", d.catalogo?.categoria.rawValue ?? "", d.dueno,
                    d.contextos.joined(separator: ";")
                ])
            }
        }
        return csv(filas)
    }

    /// Una fila por sesión. Fechas en UTC, ISO 8601.
    public static func csvAccesos(_ a: Analisis, calendario: Calendar = .current) -> String {
        var filas = [["app", "nombre_app", "categoria", "clase", "inicio", "fin",
                      "duracion_segundos", "de_madrugada", "emisor"]]
        for s in a.sesiones {
            filas.append([
                s.app, a.app(s.app)?.nombre ?? "", s.categoria.crudo, s.clase.rawValue,
                s.inicio.map(iso) ?? "", s.fin.map(iso) ?? "",
                s.duracion.map { String(Int($0.rounded())) } ?? "",
                s.esDeMadrugada(calendario) ? "1" : "0", s.emisor ?? ""
            ])
        }
        return csv(filas)
    }

    static func csv(_ filas: [[String]]) -> String {
        filas.map { $0.map(campo).joined(separator: ",") }.joined(separator: "\r\n") + "\r\n"
    }

    /// Entrecomilla lo que lleva comas, comillas o saltos, y desactiva las fórmulas: una hoja de
    /// cálculo ejecutaría un campo que empiece por `=`, `+`, `-` o `@`.
    static func campo(_ texto: String) -> String {
        var valor = texto
        if let primero = valor.first, "=+-@\t\r".contains(primero) { valor = "'" + valor }
        guard valor.contains(where: { $0 == "," || $0 == "\"" || $0.isNewline }) else { return valor }
        return "\"" + valor.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    static func iso(_ fecha: Date) -> String {
        let total = Int(fecha.timeIntervalSince1970.rounded(.down))
        let dias = Int((Double(total) / 86_400).rounded(.down))
        let resto = total - dias * 86_400
        // «civil from days».
        let z = dias + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let diaDeEra = z - era * 146_097
        let anoDeEra = (diaDeEra - diaDeEra / 1460 + diaDeEra / 36_524 - diaDeEra / 146_096) / 365
        let diaDelAno = diaDeEra - (365 * anoDeEra + anoDeEra / 4 - anoDeEra / 100)
        let mp = (5 * diaDelAno + 2) / 153
        let dia = diaDelAno - (153 * mp + 2) / 5 + 1
        let mes = mp < 10 ? mp + 3 : mp - 9
        let ano = anoDeEra + era * 400 + (mes <= 2 ? 1 : 0)
        func dos(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        return "\(ano)-\(dos(mes))-\(dos(dia))T\(dos(resto / 3600)):\(dos(resto % 3600 / 60)):\(dos(resto % 60))Z"
    }

    // MARK: Markdown

    /// Resumen legible del informe. No da veredictos: cuenta lo que hay y quién lo señala.
    public static func markdown(_ a: Analisis, idioma: Idioma, calendario: Calendar = .current) -> String {
        let es = idioma == .es
        func t(_ español: String, _ ingles: String) -> String { es ? español : ingles }
        func dia(_ fecha: Date) -> String {
            let c = calendario.dateComponents([.year, .month, .day], from: fecha)
            return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
        }
        func nombre(_ id: String) -> String { limpio(a.app(id)?.nombre ?? id) }

        var l: [String] = []
        l.append("# " + t("Resumen del informe de privacidad de las apps", "App Privacy Report summary"))
        l.append("")
        if a.informe.esEjemplo {
            l.append(t("**Informe de ejemplo.** Los datos son inventados.",
                       "**Sample report.** The data is made up."))
            l.append("")
        }
        l.append(t("Periodo", "Period") + ": \(dia(a.informe.desde)) – \(dia(a.informe.hasta))")
        l.append("")
        l.append("- " + t("Apps", "Apps") + ": \(a.totales.apps)")
        l.append("- " + t("Accesos a sensores y datos", "Sensor and data accesses") + ": \(a.totales.accesos)")
        // Las mismas cifras que enseña la app (agrupadas por dominio registrable) y, entre
        // paréntesis, los nombres de host que hay detrás.
        l.append("- " + t("Dominios contactados", "Domains contacted") + ": \(a.totales.registrables) ("
                 + t("\(a.totales.dominios) nombres de host", "\(a.totales.dominios) host names") + ")")
        l.append("- " + t("Dominios con alguna señal de rastreo", "Domains with a tracking signal")
                 + ": \(a.totales.registrablesRastreo) ("
                 + t("\(a.totales.dominiosRastreo) nombres de host", "\(a.totales.dominiosRastreo) host names") + ")")
        l.append("")

        let conRastreo = a.apps.filter { $0.registrablesRastreo > 0 }.prefix(5)
        if !conRastreo.isEmpty {
            l.append("## " + t("Apps con más dominios de rastreo", "Apps with the most tracking domains"))
            l.append("")
            for app in conRastreo {
                l.append("- \(limpio(app.nombre)) (`\(limpio(app.id))`): \(app.registrablesRastreo) "
                         + t("de", "of") + " \(app.reguero.count)")
            }
            l.append("")
        }

        if !a.categorias.isEmpty {
            l.append("## " + t("Sensores y datos", "Sensors and data"))
            l.append("")
            for c in a.categorias {
                var linea = "- \(nombreCategoria(c.categoria, idioma)): \(c.sesiones) "
                    + t("accesos", "accesses") + ", \(minutos(c.tiempoTotal)) min, "
                    + "\(c.apps.count) " + t("apps", "apps")
                if c.deMadrugada > 0 {
                    linea += ", \(c.deMadrugada) " + t("de madrugada (00:00–06:00)", "at night (00:00–06:00)")
                }
                l.append(linea)
            }
            l.append("")
        }

        if !a.hallazgos.isEmpty {
            l.append("## " + t("Lo más llamativo", "What stands out"))
            l.append("")
            for h in a.hallazgos {
                let app = h.app.map(nombre) ?? ""
                let n = Int(h.valor)
                switch h.regla {
                case .masRastreo:
                    l.append("- " + t("\(app) contactó con \(n) dominios con señales de rastreo.",
                                      "\(app) contacted \(n) domains with tracking signals."))
                case .sensorDeMadrugada:
                    l.append("- " + t("\(app) usó sensores o datos de madrugada \(n) veces.",
                                      "\(app) used sensors or data at night \(n) times."))
                case .muchaUbicacion:
                    l.append("- " + t("\(app) accedió a la ubicación \(n) veces.",
                                      "\(app) accessed location \(n) times."))
                case .sesionLarga:
                    let que = Categoria.conocidas.first { $0.clave == h.detalle.first }
                        .map { nombreCategoria($0, idioma) } ?? ""
                    l.append("- " + t("\(app): una sesión de \(que.lowercased()) de \(minutos(h.valor)) minutos.",
                                      "\(app): a \(que.lowercased()) session of \(minutos(h.valor)) minutes."))
                case .rastreadorComun:
                    let d = limpio(h.detalle.first ?? "")
                    l.append("- " + t("\(n) apps contactaron con `\(d)`.", "\(n) apps contacted `\(d)`."))
                case .appsSinRastreo:
                    l.append("- " + t("\(n) apps no contactaron con ningún dominio con señales de rastreo.",
                                      "\(n) apps contacted no domain with tracking signals."))
                }
            }
            l.append("")
        }

        l.append("## " + t("Qué significa", "What this means"))
        l.append("")
        l.append(t("Una señal de rastreo indica que Apple o el catálogo de Reguero señalan el dominio. No dice qué datos se enviaron ni que haya nada indebido: puede ser normal según la app.",
                   "A tracking signal means that Apple or Reguero's catalogue flags the domain. It does not say what data was sent or that anything is wrong: it can be normal depending on the app."))
        l.append("")
        l.append(t("El catálogo recoge servicios habituales, no todos. Si un dominio no tiene señales, es que no sabemos más de él: no quiere decir nada bueno ni malo.",
                   "The catalogue covers common services, not all of them. If a domain has no signals, we know nothing more about it: that is neither good nor bad."))
        l.append("")
        l.append(t("Fuentes", "Sources") + " (\(Fuentes.versionListas)): "
                 + Fuentes.todas().filter { $0.id != "psl" }.map { "\($0.nombre) [\($0.licencia)]" }
                    .joined(separator: "; ") + ".")
        l.append("")
        return l.joined(separator: "\n")
    }

    /// Nombre de una categoría para el texto exportado.
    public static func nombreCategoria(_ c: Categoria, _ idioma: Idioma) -> String {
        let es = idioma == .es
        switch c {
        case .camara: return es ? "Cámara" : "Camera"
        case .contactos: return es ? "Contactos" : "Contacts"
        case .ubicacion: return es ? "Ubicación" : "Location"
        case .multimedia: return es ? "Biblioteca multimedia" : "Media library"
        case .microfono: return es ? "Micrófono" : "Microphone"
        case .fotos: return es ? "Fotos" : "Photos"
        case .grabacionPantalla: return es ? "Grabación de pantalla" : "Screen recording"
        case .otra(let valor): return (es ? "Otro" : "Other") + " (\(limpio(valor)))"
        }
    }

    private static func minutos(_ segundos: TimeInterval) -> Int { Int((segundos / 60).rounded()) }

    /// Quita lo que rompería el Markdown: saltos de línea, acentos graves y símbolos de formato.
    static func limpio(_ texto: String) -> String {
        String(texto.map { c -> Character in
            (c.isNewline || "`*_[]<>|#".contains(c)) ? " " : c
        })
    }
}
