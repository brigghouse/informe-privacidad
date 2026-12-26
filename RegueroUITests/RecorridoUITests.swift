import XCTest

/// Pasa por todas las pantallas y guarda una captura de cada una (el CI las sube en `capturas`),
/// para poder mirarlas sin un simulador delante. También importa ficheros de verdad.
final class RecorridoUITests: XCTestCase {
    private enum Aspecto {
        case claro, claroEnIngles, oscuroEnIngles, letraGrande

        var argumentos: [String] {
            switch self {
            case .claro: return ["-AppleLanguages", "(es)", "-AppleLocale", "es_ES"]
            case .claroEnIngles: return ["-AppleLanguages", "(en)", "-AppleLocale", "en_GB"]
            case .oscuroEnIngles: return ["-oscuro", "-AppleLanguages", "(en)", "-AppleLocale", "en_GB"]
            case .letraGrande:
                return ["-AppleLanguages", "(es)", "-AppleLocale", "es_ES",
                        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
            }
        }
    }

    @MainActor
    private func lanzar(_ argumentos: [String], _ aspecto: Aspecto) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = argumentos + aspecto.argumentos
        app.launch()
        return app
    }

    @MainActor
    private func foto(_ nombre: String) {
        // Deja acabar la transición y el crecimiento de los gráficos.
        Thread.sleep(forTimeInterval: 0.9)
        let captura = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        captura.name = nombre
        captura.lifetime = .keepAlways
        add(captura)
    }

    @MainActor
    private func ver(_ app: XCUIApplication, _ id: String, espera: TimeInterval = 12) -> XCUIElement {
        let buscado = app.descendants(matching: .any).matching(identifier: id).firstMatch
        if !buscado.waitForExistence(timeout: espera) {
            for _ in 0..<8 where !buscado.exists { app.swipeUp() }
        }
        XCTAssertTrue(buscado.exists, "No aparece \(id)")
        return buscado
    }

    /// Toca un elemento aunque haya que deslizar para que se pueda pulsar.
    @MainActor
    private func tocar(_ app: XCUIApplication, _ id: String) {
        let buscado = ver(app, id)
        for _ in 0..<6 where !buscado.isHittable { app.swipeUp() }
        buscado.tap()
    }

    /// Desplaza sin inercia hasta dejar el rótulo de una sección justo debajo de la cabecera.
    /// Arrastra por el margen izquierdo: en el centro, el dedo podría abrir una fila.
    @MainActor
    private func subirHasta(_ app: XCUIApplication, _ id: String) {
        let rotulo = app.descendants(matching: .any).matching(identifier: id).firstMatch
        for _ in 0..<8 {
            let alto = app.frame.height
            let destino = app.navigationBars.firstMatch.frame.maxY + 24
            let falta = rotulo.exists ? rotulo.frame.minY - destino : alto * 0.4
            if abs(falta) < 12 { break }
            let paso = min(max(falta, -alto * 0.4), alto * 0.4)
            let origen = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: paso > 0 ? 0.75 : 0.35))
            origen.press(forDuration: 0.05, thenDragTo: origen.withOffset(CGVector(dx: 0, dy: -paso)),
                         withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        if !rotulo.exists { foto("fallo-" + id) }
        XCTAssertTrue(rotulo.exists, "No aparece \(id)")
    }

    @MainActor
    private func atras(_ app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    @MainActor
    private func pestana(_ app: XCUIApplication, _ posicion: Int) {
        app.tabBars.buttons.element(boundBy: posicion).tap()
    }

    @MainActor
    private func recorrer(_ prefijo: String, _ aspecto: Aspecto) {
        let app = lanzar(["-reiniciar", "-ejemplo"], aspecto)
        _ = ver(app, "resumen.cifra.apps", espera: 40)
        foto(prefijo + "-10-resumen")
        if prefijo.hasPrefix("tienda") {
            subirHasta(app, "resumen.hallazgos")
        } else {
            app.swipeUp()
        }
        foto(prefijo + "-11-resumen-medio")
        app.swipeUp()
        app.swipeUp()
        foto(prefijo + "-12-resumen-final")

        pestana(app, 1)
        _ = ver(app, "app.fila.com.example.linterna")
        foto(prefijo + "-20-apps")
        tocar(app, "app.fila.com.example.linterna")
        _ = ver(app, "app.ficha.frase")
        foto(prefijo + "-21-ficha-app")
        app.swipeUp()
        foto(prefijo + "-22-ficha-app-dominios")
        atras(app)

        pestana(app, 2)
        _ = ver(app, "dominios.cuenta")
        foto(prefijo + "-30-dominios")
        tocar(app, "dominios.filtro.rastreo")
        let fila = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'dominio.fila.'")).firstMatch
        XCTAssertTrue(fila.waitForExistence(timeout: 10), "No hay dominios de rastreo")
        fila.tap()
        _ = ver(app, "dominio.ficha.nombre")
        foto(prefijo + "-31-ficha-dominio")
        app.swipeUp()
        foto(prefijo + "-32-ficha-dominio-final")

        pestana(app, 3)
        _ = ver(app, "sensores.titular.ubicacion")
        foto(prefijo + "-40-sensores")
        app.swipeUp()
        foto(prefijo + "-41-sensores-final")
    }

    @MainActor
    func testRecorridoEnClaro() {
        recorrer("claro", .claro)
    }

    @MainActor
    func testRecorridoEnOscuroYEnIngles() {
        recorrer("oscuro-en", .oscuroEnIngles)
    }

    /// Capturas para la ficha de la App Store. Solo corren en el flujo manual `capturas`, que define
    /// CAPTURAS_TIENDA; en el `ci` normal se saltan para no gastar Mac.
    private func soloParaLaTienda() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["CAPTURAS_TIENDA"] == "1", "Solo en el flujo capturas")
    }

    @MainActor
    func testTiendaEspanol() throws {
        try soloParaLaTienda()
        recorrer("tienda-es", .claro)
    }

    @MainActor
    func testTiendaIngles() throws {
        try soloParaLaTienda()
        recorrer("tienda-en", .claroEnIngles)
    }

    @MainActor
    func testRecorridoConLetraGrande() {
        recorrer("grande", .letraGrande)
    }

    @MainActor
    func testBienvenidaGuiaYAjustes() {
        let app = lanzar(["-reiniciar"], .claro)
        _ = ver(app, "bienvenida.siguiente", espera: 40)
        foto("inicio-01-bienvenida")
        tocar(app, "bienvenida.siguiente")
        foto("inicio-02-bienvenida")
        tocar(app, "bienvenida.siguiente")
        foto("inicio-03-bienvenida")
        tocar(app, "bienvenida.empezar")
        _ = ver(app, "inicio.vacio.titulo")
        foto("inicio-04-vacio")
        tocar(app, "inicio.guia")
        _ = ver(app, "guia.paso.1")
        foto("inicio-05-guia")
        app.swipeUp()
        foto("inicio-06-guia-medio")
        atras(app)
        tocar(app, "inicio.ejemplo")
        tocar(app, "resumen.exportar")
        _ = ver(app, "exportar.dominiosCSV")
        foto("hojas-01-exportar")
        tocar(app, "exportar.cerrar")
        tocar(app, "resumen.informes")
        _ = ver(app, "informes.comparar")
        foto("hojas-02-informes")
        tocar(app, "informes.cerrar")
        tocar(app, "resumen.ajustes")
        _ = ver(app, "ajustes.glosario")
        foto("hojas-03-ajustes")
        for (id, nombre) in [("ajustes.glosario", "04-glosario"), ("ajustes.quenodice", "05-quenodice"),
                             ("ajustes.fuentes", "06-fuentes"), ("ajustes.privacidad", "07-privacidad")] {
            tocar(app, id)
            foto("hojas-" + nombre)
            atras(app)
        }
        tocar(app, "ajustes.borrar")
        foto("hojas-08-borrar")
    }

    @MainActor
    func testAbrirUnSensorEnLaFichaDeUnaApp() {
        let app = lanzar(["-reiniciar", "-ejemplo"], .claro)
        _ = ver(app, "resumen.cifra.apps", espera: 40)
        pestana(app, 1)
        tocar(app, "app.fila.com.example.tiempo")
        tocar(app, "app.ficha.sensor.ubicacion")
        _ = ver(app, "sesiones.grafico")
        foto("sensor-01-franja")
        app.swipeUp()
        foto("sensor-02-sesiones")
    }

    @MainActor
    private func escribir(_ texto: String) throws -> String {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("App_Privacy_Report_v4_prueba.ndjson")
        try Data(texto.utf8).write(to: url)
        return url.path
    }

    /// Un fichero con una línea rota: se importa, avisa de la línea y no lleva la banda de ejemplo.
    @MainActor
    func testImportarUnFicheroDeVerdad() throws {
        let ruta = try escribir("""
        {"type":"networkActivity","bundleID":"com.apple.mobilesafari","domain":"doubleclick.net","domainOwner":"","context":"periodico.example.org","firstTimeStamp":"2026-12-20T10:00:00Z","timeStamp":"2026-12-22T10:00:00Z","hits":7,"initiatedType":"NonAppInitiated","domainType":1}
        {"type":"access","accessor":{"identifier":"com.prueba.camara","identifierType":"bundleID"},"category":"camera","identifier":"A","kind":"intervalBegin","timeStamp":"2026-12-21T10:00:00.000+01:00"}
        {"type":"access","accessor":{"identifier":"com.prueba.camara","identifierType":"bundleID"},"category":"camera","identifier":"A","kind":"intervalEnd","timeStamp":"2026-12-21T10:05:00.000+01:00"}
        {"rota
        """)
        let app = lanzar(["-reiniciar", "-importar", ruta], .claro)
        let cifra = ver(app, "resumen.cifra.apps", espera: 40)
        XCTAssertEqual(cifra.value as? String, "2")
        XCTAssertFalse(app.descendants(matching: .any).matching(identifier: "banda.ejemplo").firstMatch.exists)
        foto("importar-01-bien")
    }

    @MainActor
    func testImportarLoQueNoEsUnInformeLoExplica() throws {
        let app = lanzar(["-reiniciar", "-importar", try escribir("esto no es un informe\n")], .claro)
        _ = ver(app, "importando.error.noesinforme", espera: 40)
        foto("importar-02-error")
        tocar(app, "importando.cerrar")
        _ = ver(app, "inicio.vacio.titulo")
    }
}
