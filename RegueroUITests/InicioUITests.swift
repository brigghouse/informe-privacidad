import XCTest

final class InicioUITests: XCTestCase {
    @MainActor
    func testAlArrancarSinInformesSeVeElInicioVacio() {
        continueAfterFailure = false

        let app = XCUIApplication()
        // Argumento previsto en el plan: arrancar sin datos guardados.
        app.launchArguments += ["-reiniciar"]
        app.launch()

        let inicio = app.descendants(matching: .any)["inicio.vacio"]
        XCTAssertTrue(inicio.waitForExistence(timeout: 20), "No aparece la pantalla inicio.vacio")
        XCTAssertTrue(app.staticTexts["inicio.vacio.titulo"].exists)
    }
}
