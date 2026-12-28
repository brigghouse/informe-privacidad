import XCTest
@testable import Nucleo

final class AnalisisDelEjemploTests: XCTestCase {
    static let analisis = Result { () -> Analisis in
        let informe = Informe(lectura: try Ejemplo.lectura(), nombreFichero: Ejemplo.nombreFichero,
                              esEjemplo: true, versionListas: Fuentes.versionListas)
        return Analizador.analizar(informe, clasificador: try Clasificador.empaquetado(),
                                   nombres: .empaquetado(), calendario: Apoyo.calendario())
    }
    var a: Analisis { get throws { try Self.analisis.get() } }

    /// Las cifras del ejemplo, contra una tabla escrita a mano a partir de `generar-ejemplo.mjs`.
    func testTotales() throws {
        let a = try a
        XCTAssertEqual(a.informe.lectura.accesos.count, 604)
        XCTAssertEqual(a.informe.lectura.lineasIlegibles, 0)
        XCTAssertEqual(a.informe.lectura.registrosNoReconocidos, 0)
        // 14 apps; 300 sesiones normales + la de 45 min + la de madrugada; 66 dominios distintos.
        // Rastreo: los 17 dominios que marca Apple o que el catálogo da como analítica, publicidad o atribución.
        XCTAssertEqual(a.totales, Totales(apps: 14, accesos: 302, dominios: 66, dominiosRastreo: 17,
                                          registrables: 27, registrablesRastreo: 15))
        XCTAssertEqual(a.grupos().count, 27, "los totales agrupados coinciden con grupos()")
        XCTAssertEqual(a.grupos().filter(\.esRastreo).count, 15)
        XCTAssertEqual(a.dominios.reduce(0) { $0 + $1.vecesTotales }, 18_916, "suma de hits del fichero")
        XCTAssertEqual(a.dominios.reduce(0) { $0 + $1.porApp.count }, 88, "pares app–dominio")
        XCTAssertEqual(a.dias.count, 7)
        XCTAssertEqual(a.dias.first, Apoyo.fecha("2026-11-02T00:00:00+01:00"))
        XCTAssertEqual(a.dias.last, Apoyo.fecha("2026-11-08T00:00:00+01:00"))
    }

    func testAppsDelEjemplo() throws {
        let a = try a
        // id: (dominios de rastreo, dominios, sesiones)
        let tabla: [String: (Int, Int, Int)] = [
            "linterna": (9, 11, 17), "noticias": (5, 9, 2), "juego": (5, 9, 1), "compras": (4, 8, 7),
            "navegador": (3, 10, 0), "tiempo": (3, 6, 80), "deporte": (3, 6, 30), "musica": (2, 6, 20),
            "videollamadas": (0, 4, 15), "mensajes": (0, 4, 50), "fotos": (0, 4, 40), "mapas": (0, 5, 40),
            "banco": (0, 4, 0), "notas": (0, 2, 0)
        ]
        XCTAssertEqual(a.apps.count, tabla.count)
        for (nombre, esperado) in tabla {
            let app = try XCTUnwrap(a.app("com.example." + nombre), nombre)
            XCTAssertEqual(app.dominiosRastreo, esperado.0, "\(nombre): rastreo")
            XCTAssertEqual(app.dominios.count, esperado.1, "\(nombre): dominios")
            XCTAssertEqual(app.sesiones.count, esperado.2, "\(nombre): sesiones")
        }
        XCTAssertEqual(a.apps.first?.id, "com.example.linterna", "la primera es la de más rastreo")
        XCTAssertEqual(a.apps.first?.nombre, "Linterna")
        XCTAssertEqual(a.apps.prefix(5).map(\.id), ["linterna", "noticias", "juego", "compras", "deporte"].map { "com.example." + $0 })
        let linterna = try XCTUnwrap(a.app("com.example.linterna"))
        XCTAssertEqual(linterna.reguero.count, 11)
        XCTAssertEqual(linterna.reguero.filter(\.esRastreo).count, 9)
        XCTAssertEqual(linterna.reguero.map(\.veces), linterna.reguero.map(\.veces).sorted(by: >))
        XCTAssertEqual(linterna.vecesRed, linterna.reguero.reduce(0) { $0 + $1.veces })
        XCTAssertEqual(a.vecesMaximasPorRegistrable, a.apps.flatMap(\.reguero).map(\.veces).max())
        XCTAssertEqual(a.dominios(de: "com.example.notas").map(\.dominio).sorted(), ["gateway.icloud.com", "sync.notas.example.com"])
    }

    func testSensoresDelEjemplo() throws {
        let a = try a
        // categoría: (sesiones, apps, de madrugada)
        let tabla: [(Categoria, Int, Int, Int)] = [
            (.ubicacion, 162, 6, 0), (.camara, 45, 5, 0), (.fotos, 37, 2, 0), (.contactos, 20, 1, 0),
            (.multimedia, 20, 1, 0), (.microfono, 16, 3, 1), (.grabacionPantalla, 2, 1, 0)
        ]
        XCTAssertEqual(a.categorias.map(\.categoria), tabla.map(\.0), "las 7, de más a menos accesos")
        for (resumen, esperado) in zip(a.categorias, tabla) {
            XCTAssertEqual(resumen.sesiones, esperado.1, resumen.categoria.clave)
            XCTAssertEqual(resumen.apps.count, esperado.2, resumen.categoria.clave)
            XCTAssertEqual(resumen.deMadrugada, esperado.3, resumen.categoria.clave)
            XCTAssertEqual(resumen.porDia.count, 7)
            XCTAssertEqual(resumen.porDia.reduce(0) { $0 + $1.accesos }, esperado.1)
        }
        XCTAssertEqual(a.matrizSensores.reduce(0) { $0 + $1.accesos }, 302)
        XCTAssertFalse(a.matrizSensores.contains { $0.accesos == 0 })
        XCTAssertEqual(a.categorias.first?.apps.map(\.sesiones).max(), 80)
        let pantalla = try XCTUnwrap(a.sesiones.first { $0.categoria == .grabacionPantalla })
        XCTAssertEqual(pantalla.emisor, "com.example.videollamadas", "broadcaster")
        XCTAssertTrue(a.sesiones.allSatisfy { $0.clase == .intervalo })
    }

    func testDominiosDelEjemplo() throws {
        let a = try a
        let comun = try XCTUnwrap(a.dominio("app-measurement.com"))
        XCTAssertEqual(comun.porApp.count, 6)
        XCTAssertTrue(comun.marcadoPorApple)
        XCTAssertEqual(comun.senales.map(\.clave), ["apple", "catalogo"])
        XCTAssertEqual(comun.dueno, "Google LLC")
        XCTAssertEqual(comun.catalogo?.servicio, "Firebase Analytics")
        XCTAssertEqual(comun.appsOrdenadas.map(\.uso.veces), comun.appsOrdenadas.map(\.uso.veces).sorted(by: >))
        let propio = try XCTUnwrap(a.dominio("API.Linterna.example.com."), "la búsqueda normaliza")
        XCTAssertEqual(propio.senales, [])
        XCTAssertFalse(propio.esRastreo)
        XCTAssertEqual(propio.dueno, "")
        XCTAssertEqual(propio.registrable, "example.com")
        XCTAssertEqual(a.dominios.filter(\.marcadoPorApple).count, 12, "domainType 1")
        XCTAssertEqual(a.dominios.map(\.vecesTotales), a.dominios.map(\.vecesTotales).sorted(by: >))
        // Agrupados por dominio registrable.
        let grupos = a.grupos()
        XCTAssertEqual(grupos.reduce(0) { $0 + $1.dominios.count }, 66)
        let doubleclick = try XCTUnwrap(grupos.first { $0.registrable == "doubleclick.net" })
        XCTAssertEqual(doubleclick.dominios.count, 3)
        XCTAssertEqual(doubleclick.apps, 4)
        XCTAssertTrue(doubleclick.esRastreo)
    }

    func testWebsDelEjemplo() throws {
        let a = try a
        XCTAssertEqual(a.webs.map(\.contexto).sorted(), ["periodico.example.org", "tienda.example.org"])
        let periodico = try XCTUnwrap(a.webs.first { $0.contexto == "periodico.example.org" })
        XCTAssertEqual(periodico.apps, ["com.example.navegador"])
        XCTAssertEqual(periodico.dominios.count, 4)
        XCTAssertEqual(periodico.dominiosRastreo, 3)
        let analytics = try XCTUnwrap(a.dominio("www.google-analytics.com"))
        XCTAssertEqual(analytics.contextos, ["periodico.example.org"])
        let uso = try XCTUnwrap(analytics.porApp["com.example.navegador"])
        XCTAssertEqual(uso.vecesUsuario, uso.veces, "NonAppInitiated: lo inició el usuario")
        XCTAssertEqual(a.dominio("buscador.example.com")?.porApp["com.example.navegador"]?.vecesUsuario, 0)
    }

    func testHallazgosDelEjemplo() throws {
        let h = try a.hallazgos
        XCTAssertEqual(h.map(\.regla), [.masRastreo, .sensorDeMadrugada, .muchaUbicacion, .sesionLarga,
                                        .rastreadorComun, .appsSinRastreo])
        XCTAssertEqual(h[0].app, "com.example.linterna")
        XCTAssertEqual(h[0].valor, 9)
        XCTAssertEqual(h[0].detalle.count, 9)
        XCTAssertEqual(h[1].app, "com.example.juego")
        XCTAssertEqual(h[1].detalle, ["microfono"])
        XCTAssertEqual(h[2].app, "com.example.tiempo")
        XCTAssertEqual(h[2].valor, 80)
        XCTAssertEqual(h[3].app, "com.example.videollamadas")
        XCTAssertEqual(h[3].valor, 45 * 60)
        XCTAssertEqual(h[4].valor, 6)
        XCTAssertEqual(h[4].detalle.first, "app-measurement.com")
        XCTAssertEqual(h[5].valor, 6)
        XCTAssertEqual(h[5].detalle, ["banco", "fotos", "mapas", "mensajes", "notas", "videollamadas"].map { "com.example." + $0 })
        XCTAssertEqual(Set(h.map(\.id)).count, h.count)
    }

    func testElEjemploSeDesplazaParaAcabarAyer() throws {
        for zona in ["Europe/Madrid", "America/Mexico_City", "Asia/Tokyo", "Atlantic/Canary"] {
            let cal = Apoyo.calendario(zona)
            let ahora = Apoyo.fecha("2027-03-10T15:30:00Z")
            let informe = try Ejemplo.informe(ahora: ahora, calendario: cal)
            XCTAssertTrue(informe.esEjemplo)
            XCTAssertEqual(informe.importado, ahora)
            let hoy = cal.startOfDay(for: ahora)
            XCTAssertEqual(cal.startOfDay(for: informe.hasta), cal.date(byAdding: .day, value: -1, to: hoy), zona)
            XCTAssertEqual(cal.startOfDay(for: informe.desde), cal.date(byAdding: .day, value: -7, to: hoy), zona)
            let a = Analizador.analizar(informe, clasificador: Apoyo.clasificador, nombres: Apoyo.nombres, calendario: cal)
            XCTAssertEqual(a.totales.accesos, 302, zona)
            XCTAssertEqual(a.dias.count, 7, zona)
            // La hora de reloj se conserva: sigue habiendo una sola sesión de madrugada, a las 03:10.
            let nocturnas = a.sesiones.filter { $0.esDeMadrugada(cal) }
            XCTAssertEqual(nocturnas.count, 1, zona)
            let c = cal.dateComponents([.hour, .minute], from: try XCTUnwrap(nocturnas.first?.inicio))
            XCTAssertEqual([c.hour, c.minute], [3, 10], zona)
            XCTAssertEqual(a.sesiones.compactMap(\.duracion).max(), 45 * 60, zona)
        }
    }
}

final class HallazgosTests: XCTestCase {
    private func reglas(_ a: Analisis) -> [ReglaHallazgo] { a.hallazgos.map(\.regla) }

    func testH1MasRastreo() {
        let tres = Apoyo.analisis(red: ["rastreador.test", "anuncios.test", "analitica.test"].map { Apoyo.red("app", $0) })
        XCTAssertEqual(tres.hallazgos.first { $0.regla == .masRastreo }?.valor, 3)
        let dos = Apoyo.analisis(red: ["rastreador.test", "anuncios.test"].map { Apoyo.red("app", $0) })
        XCTAssertFalse(reglas(dos).contains(.masRastreo), "con 2 no llega al umbral")
    }

    func testH2Madrugada() {
        let si = Apoyo.analisis(accesos: Apoyo.sesion("app", .camara, "2026-11-02T02:00:00+01:00", "2026-11-02T02:01:00+01:00")
                                + Apoyo.sesion("app", .fotos, "2026-11-03T05:00:00+01:00", "2026-11-03T05:01:00+01:00"))
        let h = si.hallazgos.first { $0.regla == .sensorDeMadrugada }
        XCTAssertEqual(h?.valor, 2)
        XCTAssertEqual(h?.detalle, ["camara", "fotos"])
        let no = Apoyo.analisis(accesos: Apoyo.sesion("app", .camara, "2026-11-02T12:00:00+01:00", "2026-11-02T12:01:00+01:00"))
        XCTAssertFalse(reglas(no).contains(.sensorDeMadrugada))
    }

    func testH3MuchaUbicacion() {
        func accesos(_ n: Int) -> [RegistroAcceso] {
            (0..<n).flatMap { i in
                Apoyo.sesion("app", .ubicacion, "2026-11-02T10:00:\(String(format: "%02d", i))+01:00",
                             "2026-11-02T10:01:\(String(format: "%02d", i))+01:00")
            }
        }
        XCTAssertEqual(Apoyo.analisis(accesos: accesos(50)).hallazgos.first { $0.regla == .muchaUbicacion }?.valor, 50)
        XCTAssertFalse(reglas(Apoyo.analisis(accesos: accesos(49))).contains(.muchaUbicacion))
    }

    func testH4SesionLarga() {
        let larga = Apoyo.analisis(accesos: Apoyo.sesion("app", .microfono, "2026-11-02T10:00:00+01:00", "2026-11-02T10:30:01+01:00"))
        let h = larga.hallazgos.first { $0.regla == .sesionLarga }
        XCTAssertEqual(h?.valor, 1801)
        XCTAssertEqual(h?.detalle, ["microfono"])
        let justa = Apoyo.analisis(accesos: Apoyo.sesion("app", .camara, "2026-11-02T10:00:00+01:00", "2026-11-02T10:30:00+01:00"))
        XCTAssertFalse(reglas(justa).contains(.sesionLarga), "30 minutos exactos no es «más de 30»")
        let otroSensor = Apoyo.analisis(accesos: Apoyo.sesion("app", .ubicacion, "2026-11-02T10:00:00+01:00", "2026-11-02T12:00:00+01:00"))
        XCTAssertFalse(reglas(otroSensor).contains(.sesionLarga), "solo micrófono y cámara")
    }

    func testH5RastreadorComun() {
        func red(_ n: Int) -> [RegistroRed] { (0..<n).map { Apoyo.red("app\($0)", "sdk\($0 % 2).rastreador.test") } }
        let h = Apoyo.analisis(red: red(5)).hallazgos.first { $0.regla == .rastreadorComun }
        XCTAssertEqual(h?.valor, 5, "se agrupa por dominio registrable")
        XCTAssertEqual(h?.detalle.first, "rastreador.test")
        XCTAssertNil(h?.app)
        XCTAssertFalse(reglas(Apoyo.analisis(red: red(4))).contains(.rastreadorComun))
        let limpio = Apoyo.analisis(red: (0..<6).map { Apoyo.red("app\($0)", "api.nube.test") })
        XCTAssertFalse(reglas(limpio).contains(.rastreadorComun), "un dominio sin señal de rastreo no cuenta")
    }

    func testH6AppsSinRastreo() {
        let a = Apoyo.analisis(accesos: Apoyo.sesion("soloSensor", .camara, "2026-11-02T10:00:00+01:00", "2026-11-02T10:01:00+01:00"),
                               red: [Apoyo.red("limpia", "api.nube.test"), Apoyo.red("otra", "x.rastreador.test")])
        let h = a.hallazgos.first { $0.regla == .appsSinRastreo }
        XCTAssertEqual(h?.valor, 1)
        XCTAssertEqual(h?.detalle, ["limpia"], "una app sin actividad de red no entra")
        XCTAssertFalse(reglas(Apoyo.analisis(red: [Apoyo.red("otra", "x.rastreador.test")])).contains(.appsSinRastreo))
    }

    func testInformeSinNada() {
        let a = Apoyo.analisis()
        XCTAssertEqual(a.totales, Totales(apps: 0, accesos: 0, dominios: 0, dominiosRastreo: 0, registrables: 0, registrablesRastreo: 0))
        XCTAssertEqual(a.hallazgos, [])
        XCTAssertEqual(a.dias.count, 1)
        XCTAssertEqual(a.vecesMaximasPorRegistrable, 0)
    }

    func testAgregadosDeRed() {
        let a = Apoyo.analisis(red: [
            Apoyo.red("app", "SDK.Analitica.test.", veces: 3, apple: true),
            Apoyo.red("app", "sdk.analitica.test", veces: 4, contexto: "web.test"),
            Apoyo.red("otra", "sdk.analitica.test", veces: 1),
            Apoyo.red("app", "", veces: 9)
        ])
        XCTAssertEqual(a.totales.registrables, 1)
        XCTAssertEqual(a.totales.dominios, 1, "mayúsculas y punto final son el mismo dominio; el vacío se ignora")
        let d = a.dominios[0]
        XCTAssertEqual(d.dominio, "sdk.analitica.test")
        XCTAssertEqual(d.vecesTotales, 8)
        XCTAssertEqual(d.porApp["app"], UsoDominio(veces: 7, primera: Apoyo.fecha("2026-11-02T10:00:00Z"),
                                                   ultima: Apoyo.fecha("2026-11-03T10:00:00Z"), vecesUsuario: 4))
        XCTAssertTrue(d.marcadoPorApple, "basta un registro con domainType 1")
        XCTAssertEqual(d.senales.map(\.clave), ["apple", "catalogo"])
        XCTAssertEqual(d.contextos, ["web.test"])
        XCTAssertEqual(a.webs.map(\.contexto), ["web.test"])
        XCTAssertEqual(a.apps.map(\.id), ["app", "otra"])
    }

    func testPeriodoLargoSeRecortaA31Dias() {
        let a = Apoyo.analisis(accesos: Apoyo.sesion("app", .camara, "2020-01-01T10:00:00Z", "2020-01-01T10:01:00Z")
                               + Apoyo.sesion("app", .camara, "2026-11-02T10:00:00Z", "2026-11-02T10:01:00Z"))
        XCTAssertEqual(a.dias.count, 31)
        XCTAssertEqual(a.matrizSensores.count, 2)
    }
}

final class ComparadorTests: XCTestCase {
    private let base = Apoyo.analisis(
        accesos: Apoyo.sesion("a", .camara, "2026-11-02T10:00:00+01:00", "2026-11-02T10:01:00+01:00"),
        red: [Apoyo.red("a", "x.rastreador.test"), Apoyo.red("a", "api.nube.test"), Apoyo.red("b", "api.nube.test")])

    func testInformesIdenticos() {
        let c = Comparador.comparar(actual: base, anterior: base)
        XCTAssertEqual(c, Comparacion())
        XCTAssertTrue(c.sinCambios)
    }

    func testInformesDisjuntos() {
        let otro = Apoyo.analisis(
            accesos: Apoyo.sesion("z", .microfono, "2026-11-09T10:00:00+01:00", "2026-11-09T10:01:00+01:00"),
            red: [Apoyo.red("y", "y.rastreador.test")])
        let c = Comparador.comparar(actual: otro, anterior: base)
        XCTAssertEqual(c.appsNuevas, ["y", "z"])
        XCTAssertEqual(c.rastreoNuevo, [:], "lo de las apps nuevas no se repite en las otras listas")
        XCTAssertEqual(c.sensoresNuevos, [:])
        XCTAssertFalse(c.sinCambios)
    }

    func testInformesSolapados() throws {
        let nuevo = Apoyo.analisis(
            accesos: Apoyo.sesion("a", .camara, "2026-11-09T10:00:00+01:00", "2026-11-09T10:01:00+01:00")
                + Apoyo.sesion("a", .ubicacion, "2026-11-09T11:00:00+01:00", "2026-11-09T11:01:00+01:00")
                + Apoyo.sesion("a", .otra("bluetooth"), "2026-11-09T12:00:00+01:00", "2026-11-09T12:01:00+01:00"),
            red: [Apoyo.red("a", "x.rastreador.test"), Apoyo.red("a", "z.rastreador.test"),
                  Apoyo.red("a", "b.anuncios.test"), Apoyo.red("a", "nuevo.nube.test"),
                  Apoyo.red("b", "api.nube.test"), Apoyo.red("c", "api.nube.test")])
        let c = Comparador.comparar(actual: nuevo, anterior: base)
        XCTAssertEqual(c.appsNuevas, ["c"])
        XCTAssertEqual(c.rastreoNuevo, ["a": ["anuncios.test"]],
                       "solo dominios registrables de rastreo que antes no contactaba")
        XCTAssertEqual(c.sensoresNuevos, ["a": [.ubicacion, .otra("bluetooth")]])
        // Lo que desaparece no es un cambio que se muestre.
        XCTAssertTrue(Comparador.comparar(actual: base, anterior: nuevo).sinCambios)
        // La comparación se puede guardar.
        let ida = try JSONDecoder().decode(Comparacion.self, from: try JSONEncoder().encode(c))
        XCTAssertEqual(ida, c)
    }
}
