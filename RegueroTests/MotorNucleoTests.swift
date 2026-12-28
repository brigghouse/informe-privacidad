import XCTest
@testable import Nucleo
@testable import Reguero

/// El adaptador entre el paquete Nucleo y las pantallas, con ficheros de verdad.
final class MotorNucleoTests: XCTestCase {
    private var carpeta = URL(fileURLWithPath: "/")

    override func setUpWithError() throws {
        carpeta = FileManager.default.temporaryDirectory.appendingPathComponent("motor-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: carpeta)
    }

    private func motor() -> MotorNucleo {
        MotorNucleo(almacen: AlmacenFicheros(directorio: carpeta.appendingPathComponent("Informes")))
    }

    private func red(_ app: String, _ dominio: String, extra: String = "") -> String {
        #"{"type":"networkActivity","bundleID":"\#(app)","domain":"\#(dominio)","timeStamp":"2026-11-02T10:00:00Z","hits":3\#(extra)}"#
    }

    private func fichero(_ lineas: [String]) throws -> URL {
        let url = carpeta.appendingPathComponent(UUID().uuidString + "-prueba.ndjson")
        try Data(lineas.joined(separator: "\n").utf8).write(to: url)
        return url
    }

    /// Que una app hable con un subdominio señalado no convierte en rastreo lo que hacen otras.
    func testLasSenalesDeUnaAppSonLasDeSusHosts() async throws {
        let url = try fichero([
            red("com.a.mapas", "maps.google.com"), red("com.b.medida", "analytics.google.com"),
            red("com.b.medida", "maps.google.com")
        ])
        let informe = try await motor().importar(url, ahora: Date()) { _, _ in }
        let mapas = try XCTUnwrap(informe.app("com.a.mapas"))
        let medida = try XCTUnwrap(informe.app("com.b.medida"))
        XCTAssertEqual(mapas.dominiosRastreo, 0)
        XCTAssertFalse((mapas.senales["google.com"] ?? []).contains { $0.cuentaComoRastreo })
        XCTAssertEqual(medida.dominiosRastreo, 1)
        let grupo = try XCTUnwrap(informe.dominio("google.com"))
        XCTAssertTrue(grupo.esRastreo)
        let senal = try XCTUnwrap(grupo.senales.first { $0.cuentaComoRastreo })
        XCTAssertEqual(grupo.hostsPorSenal[senal], ["analytics.google.com"])
        XCTAssertTrue(grupo.bruto.isEmpty, "el fichero no trae domainType")
    }

    func testImportarDosVecesCompararYBorrarTodo() async throws {
        let motor = motor()
        let viejo = try await motor.importar(try fichero([red("com.a", "x.example.com")]), ahora: Date()) { _, _ in }
        let nuevo = try await motor.importar(
            try fichero([red("com.a", "x.example.com"), red("com.a", "doubleclick.net"), red("com.b", "x.example.com")]),
            ahora: Date()
        ) { _, _ in }
        let cambios = try await motor.comparar(nuevo.id, con: viejo.id)
        XCTAssertEqual(cambios.appsNuevas, ["com.b"])
        XCTAssertEqual(cambios.rastreoNuevo.map(\.elementos), [["doubleclick.net"]])

        let exportados = try await motor.exportar(nuevo.id, alias: [:])
        XCTAssertEqual(exportados.count, 3)
        await motor.borrarTodo()
        let quedan = await motor.indice()
        XCTAssertTrue(quedan.isEmpty)
        for exportado in exportados {
            XCTAssertFalse(FileManager.default.fileExists(atPath: exportado.direccion.path), "queda una copia exportada")
        }
    }

    func testLosErroresDeImportacionSonLosQueLaPantallaExplica() async throws {
        let casos: [([String], ErrorImportacion)] = [([], .vacio), (["hola", "adiós"], .noEsInforme)]
        for (lineas, esperado) in casos {
            do {
                _ = try await motor().importar(try fichero(lineas), ahora: Date()) { _, _ in }
                XCTFail("debía fallar con \(esperado)")
            } catch {
                XCTAssertEqual(error as? ErrorImportacion, esperado)
            }
        }
        do {
            _ = try await motor().importar(carpeta.appendingPathComponent("no-existe.ndjson"), ahora: Date()) { _, _ in }
            XCTFail("debía fallar")
        } catch {
            XCTAssertEqual(error as? ErrorImportacion, .sinPermiso)
        }
    }

    func testUnRegistroAntiguoNoQuitaLosDiasRecientes() {
        let hoy = Date(timeIntervalSince1970: 1_790_000_000)
        let dias = Formato.dias(desde: Date(timeIntervalSince1970: 0), hasta: hoy)
        XCTAssertEqual(dias.count, 31)
        XCTAssertEqual(dias.last, Formato.inicioDelDia(hoy))
    }

    @MainActor
    func testLaFranjaCondensaMilesDeSesionesSinPerderDias() {
        let tramos = (0..<5_000).map { i in
            FranjaSesiones.Tramo(
                id: i, dia: "D\(i % 7)", inicio: Double(i % 2_400) / 100, fin: Double(i % 2_400) / 100 + 0.25,
                clase: i % 2 == 0 ? .intervalo : .instante, descripcion: { "" }
            )
        }
        let condensados = FranjaSesiones.condensar(tramos)
        XCTAssertLessThan(condensados.count, 1_400)
        XCTAssertEqual(Set(condensados.map(\.dia)).count, 7)
        XCTAssertEqual(Set(condensados.map(\.id)).count, condensados.count)
    }

    /// Un informe del usuario nunca se compara con el de ejemplo, y «anterior» lo decide el periodo.
    @MainActor
    func testElAnteriorEsDelMismoTipoYDeFechasAnteriores() async throws {
        let nombre = "pruebas.\(UUID().uuidString)"
        let preferencias = try XCTUnwrap(UserDefaults(suiteName: nombre))
        defer { preferencias.removePersistentDomain(forName: nombre) }
        let almacen = AlmacenInformes(motor: motor(), preferencias: preferencias, argumentos: [])
        await almacen.arrancar()
        almacen.cargarEjemplo()
        try await esperar { almacen.indice.count == 1 && almacen.importacion == nil }
        almacen.importar(try fichero([red("com.a", "x.example.com")]))
        try await esperar { almacen.indice.count == 2 && almacen.importacion == nil }
        XCTAssertEqual(almacen.activo?.esEjemplo, false)
        XCTAssertNil(almacen.anteriorAlActivo)
        almacen.cargarEjemplo()
        try await esperar { almacen.indice.count == 3 && almacen.importacion == nil }
        XCTAssertEqual(almacen.anteriorAlActivo?.esEjemplo, true)
    }

    /// 60.000 líneas y 140 apps. Mientras se importa, el hilo principal tiene que seguir libre:
    /// se le pide un latido cada 5 ms y se mide el mayor retraso.
    @MainActor
    func testImportarUnInformeGrandeNoBloqueaElHiloPrincipal() async throws {
        let url = carpeta.appendingPathComponent("grande.ndjson")
        try InformeGrande.escribir(en: url)
        let motor = motor()
        let inicio = Date()
        let importacion = Task.detached { try await motor.importar(url, ahora: Date()) { _, _ in } }
        let latidos = Task { @MainActor () -> Double in
            var peor = 0.0
            while !Task.isCancelled {
                let antes = Date()
                try? await Task.sleep(nanoseconds: 5_000_000)
                peor = max(peor, Date().timeIntervalSince(antes) - 0.005)
            }
            return peor
        }
        let informe = try await importacion.value
        let segundos = Date().timeIntervalSince(inicio)
        latidos.cancel()
        let pausa = await latidos.value

        let pintar = Date()
        _ = GraficoDias(titulo: "", informe: informe, id: "")
        let grafico = Date().timeIntervalSince(pintar)
        print(String(
            format: "INFORME GRANDE: importar %.2f s, mayor pausa %.0f ms, preparar el gráfico %.0f ms",
            segundos, pausa * 1_000, grafico * 1_000
        ))
        XCTAssertEqual(informe.apps.count, InformeGrande.apps)
        XCTAssertEqual(informe.totalAccesos, InformeGrande.lineas / 3)
        XCTAssertEqual(informe.lineasIlegibles, 0)
        // Los topes son para Apple Silicon, como el iPhone. En un Mac Intel solo se vigila que acabe.
        #if arch(arm64)
        XCTAssertLessThan(segundos, 30)
        XCTAssertLessThan(pausa, 0.25)
        #else
        XCTAssertLessThan(segundos, 180)
        #endif
        XCTAssertLessThan(grafico, 0.05)
    }

    @MainActor
    private func esperar(_ condicion: () -> Bool) async throws {
        for _ in 0..<200 where !condicion() { try await Task.sleep(nanoseconds: 50_000_000) }
        XCTAssertTrue(condicion())
    }
}
