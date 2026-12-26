import XCTest

/// Pasa por todas las pantallas y guarda una captura de cada una (el CI las sube en `capturas`),
/// para poder mirarlas sin un simulador delante. También importa ficheros de verdad.
final class RecorridoUITests: XCTestCase {
    private enum Aspecto {
        case claro, oscuro, claroEnIngles, oscuroEnIngles, letraGrande

        var argumentos: [String] {
            switch self {
            case .claro: return ["-AppleLanguages", "(es)", "-AppleLocale", "es_ES"]
            case .oscuro: return ["-oscuro", "-AppleLanguages", "(es)", "-AppleLocale", "es_ES"]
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
        _ = ver(app, "resumen.grafico.total", espera: 40)
        foto(prefijo + "-10-resumen")
        subirHasta(app, "resumen.rastreo")
        foto(prefijo + "-11-rastreo")
        subirHasta(app, "resumen.hallazgos")
        foto(prefijo + "-12-hallazgos")

        pestana(app, 1)
        _ = ver(app, "app.fila.com.example.linterna")
        foto(prefijo + "-20-apps")
        tocar(app, "app.fila.com.example.linterna")
        _ = ver(app, "app.ficha.frase")
        foto(prefijo + "-21-ficha-app")
        app.swipeUp()
        foto(prefijo + "-22-ficha-app-dominios")
        atras(app)
        tocar(app, "app.fila.com.example.tiempo")
        tocar(app, "app.ficha.sensor.ubicacion")
        _ = ver(app, "sesiones.grafico")
        foto(prefijo + "-23-sesiones")
        app.swipeUp()
        foto(prefijo + "-24-sesiones-lista")

        pestana(app, 2)
        _ = ver(app, "dominios.cuenta")
        foto(prefijo + "-30-dominios")
        tocar(app, "dominios.filtro")
        foto(prefijo + "-31-filtro")
        tocar(app, "dominios.filtro.rastreo")
        let fila = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'dominio.fila.'")).firstMatch
        XCTAssertTrue(fila.waitForExistence(timeout: 10), "No hay dominios de rastreo")
        fila.tap()
        _ = ver(app, "dominio.ficha.nombre")
        foto(prefijo + "-32-ficha-dominio")
        app.swipeUp()
        foto(prefijo + "-33-ficha-dominio-final")

        pestana(app, 0)
        for _ in 0..<6 where !elemento(app, "resumen.sensor.ubicacion").isHittable { app.swipeDown() }
        tocar(app, "resumen.sensor.ubicacion")
        _ = ver(app, "sensores.dia.ubicacion.total")
        foto(prefijo + "-40-sensor")
    }

    @MainActor
    private func elemento(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @MainActor
    func testRecorridoEnClaro() {
        recorrer("claro", .claro)
    }

    @MainActor
    func testRecorridoEnOscuro() {
        recorrer("oscuro", .oscuro)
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
    private func hojas(_ prefijo: String, _ aspecto: Aspecto) {
        let app = lanzar(["-reiniciar"], aspecto)
        _ = ver(app, "inicio.vacio.titulo", espera: 40)
        foto(prefijo + "-01-inicio")
        tocar(app, "inicio.guia")
        _ = ver(app, "guia.paso.1")
        foto(prefijo + "-02-guia")
        atras(app)
        tocar(app, "inicio.ejemplo")
        tocar(app, "resumen.mas")
        tocar(app, "resumen.exportar")
        _ = ver(app, "exportar.dominiosCSV")
        foto(prefijo + "-03-exportar")
        tocar(app, "exportar.cerrar")
        tocar(app, "resumen.informes")
        _ = ver(app, "informes.comparar")
        foto(prefijo + "-04-informes")
        tocar(app, "informes.cerrar")
        tocar(app, "resumen.mas")
        tocar(app, "resumen.ajustes")
        _ = ver(app, "ajustes.glosario")
        foto(prefijo + "-05-ajustes")
        for (id, nombre) in [("ajustes.glosario", "06-glosario"), ("ajustes.quenodice", "07-quenodice"),
                             ("ajustes.fuentes", "08-fuentes"), ("ajustes.privacidad", "09-privacidad")] {
            tocar(app, id)
            foto(prefijo + "-" + nombre)
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
        tocar(app, "ajustes.borrar")
        foto(prefijo + "-10-borrar")
    }

    @MainActor
    func testHojasEnClaro() { hojas("hojas-claro", .claro) }

    @MainActor
    func testHojasEnOscuroYEnIngles() { hojas("hojas-oscuro-en", .oscuroEnIngles) }

    @MainActor
    func testInicioConLetraGrande() {
        let app = lanzar(["-reiniciar"], .letraGrande)
        _ = ver(app, "inicio.vacio.titulo", espera: 40)
        foto("grande-01-inicio")
    }

    /// Un informe de 14 MB: se importa, dice cuánto tarda y las listas siguen respondiendo.
    @MainActor
    func testImportarUnInformeGrandeYRecorrerlo() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("App_Privacy_Report_v4_grande.ndjson")
        try InformeGrande.escribir(en: url)
        let app = lanzar(["-reiniciar", "-importar", url.path], .claro)
        let inicio = Date()
        _ = ver(app, "resumen.grafico.total", espera: 180)
        print(String(format: "INFORME GRANDE EN PANTALLA: %.1f s", Date().timeIntervalSince(inicio)))
        XCTAssertFalse(elemento(app, "banda.ejemplo").exists)
        foto("grande-datos-01-resumen")
        pestana(app, 1)
        app.swipeUp(velocity: .fast)
        app.swipeUp(velocity: .fast)
        foto("grande-datos-02-apps")
        let fila = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'app.fila.'")).element(boundBy: 2)
        fila.tap()
        _ = ver(app, "app.ficha.frase")
        tocar(app, "app.ficha.sensor.ubicacion")
        _ = ver(app, "sesiones.grafico")
        foto("grande-datos-03-sesiones")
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
        XCTAssertEqual(ver(app, "resumen.grafico.total", espera: 40).value as? String, "1")
        XCTAssertTrue(ver(app, "resumen.aviso").exists)
        XCTAssertEqual(ver(app, "resumen.apps.todas").value as? String, "2")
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
