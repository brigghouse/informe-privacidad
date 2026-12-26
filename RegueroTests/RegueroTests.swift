import UIKit
import XCTest
@testable import Reguero

final class RegueroTests: XCTestCase {
    @MainActor
    func testElTinteTieneVarianteClaraYOscura() throws {
        let tinte = try XCTUnwrap(UIColor(named: "AccentColor"))
        let claro = tinte.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        let oscuro = tinte.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark))
        XCTAssertNotEqual(claro, oscuro)
    }

    /// Un símbolo mal escrito deja un hueco sin avisar.
    @MainActor
    func testLosSimbolosExisten() {
        let categorias: [CategoriaVista] = [
            .camara, .contactos, .ubicacion, .multimedia, .microfono, .fotos, .grabacionPantalla, .otra("x")
        ]
        let senales: [SenalVista] = [
            .apple, .listaRastreo, .listaPublicidad, .catalogo(empresa: "", servicio: "", categoria: .otros)
        ]
        let sueltos = [
            "sensor.fill", "network", "lock.iphone", "globe", "app.dashed", "tray.full", "ellipsis", "moon.fill",
            "square.stack.3d.up.fill", "minus.circle.fill", "clock.fill", "chart.bar.fill", "square.grid.2x2.fill",
            "doc.badge.ellipsis", "equal.circle", "tablecells", "doc.text", "arrow.up.arrow.down", "4.circle.fill",
            "line.3.horizontal.decrease", "line.3.horizontal.decrease.circle.fill"
        ]
        for nombre in categorias.map(\.simbolo) + senales.map(\.simbolo) + sueltos {
            XCTAssertNotNil(UIImage(systemName: nombre), "No existe el símbolo \(nombre)")
        }
    }

    func testLasCadenasTienenTraduccion() {
        // Una clave sin traducir devuelve la propia clave.
        for clave in ["pestana.resumen", "inicio.importar", "error.vacio.titulo", "veces.otros", "categoria.camara"] {
            XCTAssertNotEqual(L(clave), clave)
        }
        XCTAssertFalse(Ln("veces", 3).contains("%"))
        XCTAssertFalse(L("duracion.h.min", "2", "10").contains("%"))
    }

    func testLaDuracionSeEscribeConSuUnidad() {
        XCTAssertEqual(Formato.duracion(45), "45 s")
        XCTAssertEqual(Formato.duracion(38 * 60), "38 min")
        XCTAssertEqual(Formato.duracion(2 * 3_600 + 10 * 60), "2 h 10 min")
        XCTAssertEqual(Formato.duracion(3 * 3_600), "3 h")
    }

    func testUnaSesionSinFinNoTieneDuracion() {
        let inicio = Date(timeIntervalSince1970: 1_000_000)
        let abierta = SesionVista(id: 1, app: "a", categoria: .camara, inicio: inicio, fin: nil, emisor: nil)
        XCTAssertNil(abierta.duracion)
        XCTAssertTrue(abierta.sinCierre)
        let cerrada = SesionVista(
            id: 2, app: "a", categoria: .camara, inicio: inicio, fin: inicio.addingTimeInterval(90), emisor: nil
        )
        XCTAssertEqual(cerrada.duracion, 90)
    }

    func testUnaSenalDeInfraestructuraNoCuentaComoRastreo() {
        XCTAssertFalse(SenalVista.catalogo(empresa: "A", servicio: "B", categoria: .infraestructura).cuentaComoRastreo)
        XCTAssertTrue(SenalVista.catalogo(empresa: "A", servicio: "B", categoria: .atribucion).cuentaComoRastreo)
        XCTAssertTrue(SenalVista.apple.cuentaComoRastreo)
    }

    @MainActor
    func testElAlmacenCargaElEjemploYLoBorraTodo() async throws {
        let nombre = "pruebas.\(UUID().uuidString)"
        let preferencias = try XCTUnwrap(UserDefaults(suiteName: nombre))
        defer { preferencias.removePersistentDomain(forName: nombre) }
        let almacen = AlmacenInformes(motor: MotorDeMuestra(), preferencias: preferencias, argumentos: [])
        await almacen.arrancar()
        XCTAssertNil(almacen.activo)

        almacen.cargarEjemplo()
        for _ in 0..<100 where almacen.activo == nil {
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        let informe = try XCTUnwrap(almacen.activo)
        XCTAssertTrue(informe.esEjemplo)
        XCTAssertNil(almacen.importacion)
        XCTAssertEqual(almacen.indice.count, 1)
        let linterna = try XCTUnwrap(informe.app("com.example.linterna"))
        XCTAssertEqual(linterna.dominiosRastreo, 9)

        almacen.renombrar("com.example.linterna", como: "  Mi linterna ")
        XCTAssertEqual(almacen.nombre(de: linterna), "Mi linterna")
        almacen.renombrar("com.example.linterna", como: "")
        XCTAssertEqual(almacen.nombre(de: linterna), linterna.nombreDeducido)

        await almacen.borrarTodo()
        XCTAssertNil(almacen.activo)
        XCTAssertTrue(almacen.indice.isEmpty)
    }

    @MainActor
    func testUnFicheroQueNoEsInformeDejaElErrorEnPantalla() async throws {
        let nombre = "pruebas.\(UUID().uuidString)"
        let preferencias = try XCTUnwrap(UserDefaults(suiteName: nombre))
        defer { preferencias.removePersistentDomain(forName: nombre) }
        let almacen = AlmacenInformes(motor: MotorQueFalla(), preferencias: preferencias, argumentos: [])
        await almacen.arrancar()
        almacen.importar(URL(fileURLWithPath: "/tmp/no-existe.ndjson"))
        for _ in 0..<100 where almacen.importacion != .error(.vacio) {
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        XCTAssertEqual(almacen.importacion, .error(.vacio))
        almacen.descartarError()
        XCTAssertNil(almacen.importacion)
    }
}

/// Motor que rechaza toda importación con «vacío».
private actor MotorQueFalla: MotorInformes {
    func indice() async -> [EntradaIndice] { [] }
    func cargar(_ id: UUID) async throws -> InformeVista { throw ErrorImportacion.noEsInforme }
    func importar(
        _ fichero: URL, ahora: Date,
        progreso: @escaping @Sendable (Int64, Int64) -> Void
    ) async throws -> InformeVista {
        progreso(1, 2)
        throw ErrorImportacion.vacio
    }
    func importarEjemplo(ahora: Date) async throws -> InformeVista { throw ErrorImportacion.vacio }
    func borrar(_ id: UUID) async {}
    func borrarTodo() async {}
    func comparar(_ nuevo: UUID, con anterior: UUID) async throws -> ComparacionVista {
        throw ErrorImportacion.noEsInforme
    }
    func exportar(_ id: UUID, alias: [String: String]) async throws -> [FicheroExportado] { [] }
    func fuentes() async -> [FuenteDatos] { [] }
}
