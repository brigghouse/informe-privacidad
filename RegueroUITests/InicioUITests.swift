import XCTest

/// Flujo principal con el informe de ejemplo. Las pruebas buscan por identificador de
/// accesibilidad; la app arranca en español para que los pocos textos que se miran sean fijos.
final class InicioUITests: XCTestCase {
    @MainActor
    private func lanzar(_ argumentos: [String]) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += argumentos + ["-AppleLanguages", "(es)", "-AppleLocale", "es_ES"]
        app.launch()
        return app
    }

    @MainActor
    private func elemento(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Espera el elemento y, si no está a la vista, desliza hacia arriba hasta encontrarlo.
    @MainActor
    @discardableResult
    private func buscar(_ app: XCUIApplication, _ id: String, espera: TimeInterval = 15) -> XCUIElement {
        let buscado = elemento(app, id)
        if buscado.waitForExistence(timeout: espera) { return buscado }
        for _ in 0..<6 where !buscado.exists {
            app.swipeUp()
        }
        XCTAssertTrue(buscado.exists, "No aparece \(id)")
        return buscado
    }

    @MainActor
    private func tocarPestana(_ app: XCUIApplication, _ posicion: Int) {
        let boton = app.tabBars.buttons.element(boundBy: posicion)
        XCTAssertTrue(boton.waitForExistence(timeout: 15), "No hay barra de pestañas")
        boton.tap()
    }

    @MainActor
    func testAlArrancarSinInformesSeVeLaBienvenidaYLuegoElInicioVacio() {
        let app = lanzar(["-reiniciar"])
        buscar(app, "bienvenida.siguiente", espera: 30).tap()
        buscar(app, "bienvenida.siguiente").tap()
        buscar(app, "bienvenida.empezar").tap()
        buscar(app, "inicio.vacio.titulo")
        XCTAssertTrue(elemento(app, "inicio.importar").exists)
        XCTAssertTrue(elemento(app, "inicio.guia").exists)
    }

    @MainActor
    func testDeLaBienvenidaAlResumenDelEjemplo() {
        let app = lanzar(["-reiniciar"])
        buscar(app, "bienvenida.saltar", espera: 30).tap()
        buscar(app, "inicio.ejemplo").tap()
        buscar(app, "banda.ejemplo", espera: 30)
        for cifra in ["apps", "accesos", "dominios", "rastreo"] {
            let casilla = buscar(app, "resumen.cifra." + cifra)
            let valor = (casilla.value as? String) ?? ""
            XCTAssertFalse(valor.isEmpty || valor == "0", "La cifra \(cifra) está vacía")
        }
    }

    @MainActor
    func testBuscarLaLinternaYVerSusNueveDominiosDeRastreo() {
        let app = lanzar(["-reiniciar", "-ejemplo"])
        buscar(app, "resumen.cifra.apps", espera: 30)
        tocarPestana(app, 1)
        let campo = app.searchFields.firstMatch
        XCTAssertTrue(campo.waitForExistence(timeout: 15), "No hay campo de búsqueda")
        campo.tap()
        campo.typeText("linterna")
        buscar(app, "app.fila.com.example.linterna").tap()
        let frase = buscar(app, "app.ficha.frase")
        XCTAssertTrue(frase.label.contains("9"), "La ficha no dice 9 dominios de rastreo: \(frase.label)")
    }

    @MainActor
    func testFiltrarDominiosDeRastreoYVerLaFuenteDeLaSenal() {
        let app = lanzar(["-reiniciar", "-ejemplo"])
        buscar(app, "resumen.cifra.apps", espera: 30)
        tocarPestana(app, 2)
        buscar(app, "dominios.filtro.rastreo").tap()
        let fila = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'dominio.fila.'")).firstMatch
        XCTAssertTrue(fila.waitForExistence(timeout: 15), "No hay dominios de rastreo")
        fila.tap()
        buscar(app, "dominio.ficha.nombre")
        buscar(app, "dominio.senal.fuente")
    }

    @MainActor
    func testLaPestanaDeSensoresMuestraCategorias() {
        let app = lanzar(["-reiniciar", "-ejemplo"])
        buscar(app, "resumen.cifra.apps", espera: 30)
        tocarPestana(app, 3)
        buscar(app, "sensores.titular.ubicacion")
    }

    @MainActor
    func testCompararDosEjemplosDiceSinCambios() {
        let app = lanzar(["-reiniciar", "-ejemplo"])
        buscar(app, "resumen.informes", espera: 30).tap()
        buscar(app, "informes.ejemplo").tap()
        buscar(app, "resumen.informes", espera: 30).tap()
        buscar(app, "informes.comparar").tap()
        buscar(app, "comparacion.vacio")
    }

    @MainActor
    func testBorrarTodoVuelveAlInicioSinInformes() {
        let app = lanzar(["-reiniciar", "-ejemplo"])
        buscar(app, "resumen.ajustes", espera: 30).tap()
        buscar(app, "ajustes.borrar").tap()
        let confirmar = app.buttons["Borrar todo"].firstMatch
        XCTAssertTrue(confirmar.waitForExistence(timeout: 10), "No aparece la confirmación")
        confirmar.tap()
        buscar(app, "inicio.vacio.titulo", espera: 20)
    }
}
