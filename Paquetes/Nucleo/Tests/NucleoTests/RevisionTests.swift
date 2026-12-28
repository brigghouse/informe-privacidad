import XCTest
@testable import Nucleo

/// Fallos encontrados en la revisión de código. Cada prueba fallaba antes de su arreglo.
final class RevisionTests: XCTestCase {
    private func red(_ dominio: String, app: String = "a.b", hits: String = "1") -> String {
        #"{"type":"networkActivity","bundleID":"\#(app)","domain":"\#(dominio)","timeStamp":"2026-11-02T10:00:00Z","hits":\#(hits)}"#
    }

    /// Dos `hits` enormes sumados desbordaban `Int` y cerraban la app.
    func testHitsEnormesNoDesbordanLaSuma() throws {
        let texto = [String](repeating: red("x.test", hits: "\"\(Int.max)\""), count: 3).joined(separator: "\n")
        let lectura = try LectorNDJSON().leer(datos: Data(texto.utf8))
        XCTAssertTrue(lectura.red.allSatisfy { $0.veces <= LectorNDJSON.vecesMaximas })
        let a = Apoyo.analisis(red: lectura.red)
        XCTAssertEqual(a.dominios.first?.vecesTotales, 3 * LectorNDJSON.vecesMaximas)
    }

    /// Una línea sin fin se guardaba entera en memoria (hasta los 300 MB del límite).
    func testUnaLineaDesmesuradaSeDescartaYLaLecturaSigue() async throws {
        let url = Apoyo.temporal("linea-larga.ndjson")
        defer { try? FileManager.default.removeItem(at: url) }
        var datos = Data((red("uno.test") + "\n" + #"{"type":""#).utf8)
        datos.append(Data(repeating: 97, count: LectorNDJSON.lineaMaxima * 3))
        datos.append(Data(("\"}\n" + red("dos.test")).utf8))
        try datos.write(to: url)
        for r in [try LectorNDJSON().leer(datos: datos), try await LectorNDJSON().leer(url: url)] {
            XCTAssertEqual(r.red.map(\.dominio), ["uno.test", "dos.test"])
            XCTAssertEqual(r.lineasIlegibles, 1)
            XCTAssertEqual(r.registrosNoReconocidos, 0)
            XCTAssertEqual(r.lineasTotales, 3)
        }
    }

    /// Buscar los sufijos de un nombre con miles de etiquetas costaba tiempo cuadrático.
    func testUnDominioImposibleCuentaComoIlegible() throws {
        let largo = [String](repeating: "a", count: 20_000).joined(separator: ".")
        let r = try LectorNDJSON().leer(datos: Data((red(largo) + "\n" + red("x.test")).utf8))
        XCTAssertEqual(r.red.map(\.dominio), ["x.test"])
        XCTAssertEqual(r.lineasIlegibles, 1)
    }

    func testDemasiadosRegistrosSeRechazan() {
        let texto = (0..<5).map { red("d\($0).test") }.joined(separator: "\n")
        XCTAssertThrowsError(try LectorNDJSON(limiteRegistros: 4).leer(datos: Data(texto.utf8))) {
            guard case ErrorLectura.demasiadoGrande = $0 else { return XCTFail("\($0)") }
        }
        XCTAssertNoThrow(try LectorNDJSON(limiteRegistros: 5).leer(datos: Data(texto.utf8)))
    }

    /// La interfaz enseña dominios registrables: la «app con más» tiene que serlo con esa cuenta.
    func testLaAppConMasRastreoSeDecidePorDominioRegistrable() {
        let a = Apoyo.analisis(red: (0..<6).map { Apoyo.red("muchosHosts", "h\($0).rastreador.test") }
            + ["rastreador.test", "anuncios.test", "analitica.test"].map { Apoyo.red("tresEmpresas", $0) })
        XCTAssertEqual(a.apps.first?.id, "tresEmpresas")
        XCTAssertEqual(a.app("muchosHosts")?.registrablesRastreo, 1)
        let h1 = a.hallazgos.first { $0.regla == .masRastreo }
        XCTAssertEqual(h1?.app, "tresEmpresas")
        XCTAssertEqual(h1?.valor, 3)
        let md = Exportador.markdown(a, idioma: .es, calendario: Apoyo.calendario())
        XCTAssertTrue(md.contains("(`muchosHosts`): 1 de 1"), md)
    }

    /// Muchos servicios cambian de nombre de host cada día: no son «dominios de rastreo nuevos».
    func testUnHostNuevoDelMismoRastreadorNoEsUnCambio() {
        let antes = Apoyo.analisis(red: [Apoyo.red("a", "h1.rastreador.test")])
        let ahora = Apoyo.analisis(red: [Apoyo.red("a", "h2.rastreador.test")])
        XCTAssertTrue(Comparador.comparar(actual: ahora, anterior: antes).sinCambios)
    }

    /// Las señales se recalculan con el catálogo de la versión instalada, no con el del día en
    /// que se importó: la fecha exportada tiene que ser la de ese catálogo.
    func testElResumenCitaLaFechaDelCatalogoQueUsa() {
        let a = Apoyo.analisis(red: [Apoyo.red("a", "x.rastreador.test")])   // versionListas: "prueba"
        let md = Exportador.markdown(a, idioma: .es, calendario: Apoyo.calendario())
        XCTAssertTrue(md.contains("Fuentes (\(Fuentes.versionListas))"))
        XCTAssertFalse(md.contains("(prueba)"))
    }

    /// «Datos en bruto» decía `domainType: 2` aunque el fichero no trajera la clave.
    func testLosTiposDeAppleSonLosDelFichero() throws {
        let sin = try LectorNDJSON().leer(datos: Data(red("x.test").utf8))
        XCTAssertEqual(Apoyo.analisis(red: sin.red).dominios.first?.tiposApple, [])
        let con = Apoyo.analisis(red: [Apoyo.red("a", "x.test", apple: true), Apoyo.red("b", "x.test")])
        XCTAssertEqual(con.dominios.first?.tiposApple, [1, 2])
    }
}
