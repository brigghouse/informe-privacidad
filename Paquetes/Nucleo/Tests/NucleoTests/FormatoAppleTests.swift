import XCTest
@testable import Nucleo

/// El formato que documenta Apple en «Inspecting app activity data», clave por clave, y lo que
/// podría cambiar sin avisar: campos nuevos, valores desconocidos y ficheros a medias.
final class FormatoAppleTests: XCTestCase {
    private func leer(_ lineas: String...) throws -> ResultadoLectura {
        try LectorNDJSON().leer(datos: Data(lineas.joined(separator: "\n").utf8))
    }

    private func acceso(_ categoria: String, _ id: String, _ kind: String, _ fecha: String, extra: String = "") -> String {
        #"{"accessor":{"identifier":"com.example.calendar","identifierType":"bundleID"},"category":"\#(categoria)","identifier":"\#(id)","kind":"\#(kind)","timeStamp":"\#(fecha)","type":"access"\#(extra)}"#
    }

    private func red(_ extra: String) -> String {
        #"{"type":"networkActivity","bundleID":"com.example.App1","domain":"api.example.com","timeStamp":"2021-06-06T16:15:59Z"\#(extra)}"#
    }

    /// Las siete categorías de la tabla, emparejadas por `identifier` aunque el fin venga antes.
    func testLasSieteCategoriasSeEmparejanPorIdentificador() throws {
        let categorias: [(String, Categoria)] = [
            ("camera", .camara), ("contacts", .contactos), ("location", .ubicacion),
            ("mediaLibrary", .multimedia), ("microphone", .microfono), ("photos", .fotos),
            ("screenRecording", .grabacionPantalla)
        ]
        for (cruda, esperada) in categorias {
            let r = try leer(
                acceso(cruda, "A", "intervalEnd", "2021-08-06T15:46:43.532-07:00"),
                acceso(cruda, "B", "intervalBegin", "2021-08-06T15:46:20.000-07:00"),
                acceso(cruda, "A", "intervalBegin", "2021-08-06T15:46:13.532-07:00")
            )
            XCTAssertEqual(r.lineasIlegibles, 0, cruda)
            let sesiones = Sesiones.emparejar(r.accesos)
            XCTAssertEqual(sesiones.map(\.categoria), [esperada, esperada], cruda)
            XCTAssertEqual(sesiones.map(\.clase), [.intervalo, .sinCierre], cruda)
            XCTAssertEqual(try XCTUnwrap(sesiones[0].duracion), 30, accuracy: 0.001, cruda)
        }
    }

    /// `broadcaster` solo viene en la grabación de pantalla.
    func testBroadcasterEsOpcional() throws {
        let emisor = #","broadcaster":{"identifier":"com.apple.springboard","identifierType":"bundleID"}"#
        let r = try leer(
            acceso("screenRecording", "A", "intervalBegin", "2021-08-06T15:46:13.532-07:00", extra: emisor),
            acceso("screenRecording", "A", "intervalEnd", "2021-08-06T15:47:13.532-07:00", extra: emisor),
            acceso("camera", "B", "intervalBegin", "2021-08-06T16:00:00-07:00"),
            acceso("camera", "C", "intervalBegin", "2021-08-06T16:01:00-07:00", extra: #","broadcaster":null"#)
        )
        XCTAssertEqual(Sesiones.emparejar(r.accesos).map(\.emisor), ["com.apple.springboard", nil, nil])
    }

    /// El ejemplo de red de la documentación, con sus diez claves.
    func testRegistroDeRedDeLaDocumentacion() throws {
        let r = try leer(#"{"domain":"api.example.com","firstTimeStamp":"2021-06-06T16:15:48Z","context":"","timeStamp":"2021-06-06T16:15:59Z","domainType":2,"initiatedType":"AppInitiated","hits":10,"type":"networkActivity","domainOwner":"","bundleID":"com.example.App1"}"#)
        XCTAssertEqual(r.red, [
            RegistroRed(app: "com.example.App1", dominio: "api.example.com", dueno: "", contexto: "",
                        primera: Apoyo.fecha("2021-06-06T16:15:48Z"), ultima: Apoyo.fecha("2021-06-06T16:15:59Z"),
                        veces: 10, iniciadaPor: .app, tipoApple: 2, extras: [:])
        ])
    }

    func testQuienInicioLaConexionYDesdeQueWeb() throws {
        let r = try leer(
            red(#","initiatedType":"AppInitiated""#),
            red(#","initiatedType":"NonAppInitiated","context":"periodico.example.org","domainOwner":"Example Inc.""#),
            red(#","initiatedType":"AlgoNuevo""#),
            red("")
        )
        XCTAssertEqual(r.red.count, 4)
        XCTAssertEqual(r.red[0].iniciadaPor, .app)
        XCTAssertEqual(r.red[1].iniciadaPor, Iniciador(crudo: "NonAppInitiated"))
        XCTAssertNotEqual(r.red[1].iniciadaPor, .app)
        XCTAssertNotEqual(r.red[2].iniciadaPor, .app, "lo desconocido no se atribuye a la app")
        XCTAssertEqual(r.red[1].contexto, "periodico.example.org")
        XCTAssertEqual(r.red[1].dueno, "Example Inc.")
    }

    /// Solo `domainType` 1 es una señal de Apple. Ni 2, ni un valor futuro, ni la falta de clave.
    func testSoloElTipoUnoEsSenalDeApple() throws {
        let clasificador = try Clasificador.empaquetado()
        for (extra, senalado) in [(#","domainType":1"#, true), (#","domainType":2"#, false),
                                  (#","domainType":3"#, false), (#","domainType":null"#, false), ("", false)] {
            let informe = Informe(
                lectura: try leer(red(extra)), nombreFichero: "x.ndjson", esEjemplo: false,
                importado: Date(), versionListas: Fuentes.versionListas
            )
            let analisis = Analizador.analizar(
                informe, clasificador: clasificador, nombres: NombresApps.empaquetado(idioma: .es), calendario: .current
            )
            XCTAssertEqual(analisis.grupos().first?.dominios.first?.marcadoPorApple, senalado, extra)
        }
    }

    /// El mismo instante escrito de seis formas: con y sin milésimas, con desfase o con Z.
    func testMarcasDeHora() throws {
        let formas = ["2021-08-06T22:46:13Z", "2021-08-06T22:46:13.000Z", "2021-08-06T15:46:13-07:00",
                      "2021-08-06T15:46:13.000-07:00", "2021-08-07T04:16:13+05:30", "2021-08-07T00:46:13.000+0200"]
        for forma in formas {
            let r = try leer(acceso("photos", "A", "intervalBegin", forma))
            XCTAssertEqual(try XCTUnwrap(r.accesos.first?.fecha.timeIntervalSince1970), 1_628_289_973, accuracy: 0.0005, forma)
        }
    }

    func testCamposNuevosYValoresDeOtroTipoNoEstropeanElRegistro() throws {
        let r = try leer(
            acceso("camera", "A", "intervalBegin", "2021-08-06T15:46:13.532-07:00", extra: #","campoNuevo":{"a":[1,2]},"otro":null"#),
            red(#","hits":"12","domainType":"1","campoNuevo":[true]"#),
            red(#","hits":-3"#),
            red(#","domainOwner":null,"context":null"#)
        )
        XCTAssertEqual(r.accesos.count, 1)
        XCTAssertEqual(r.red.map(\.veces), [12, 0, 1])
        XCTAssertEqual(r.red[0].tipoApple, 1)
        XCTAssertEqual(r.red[0].extras["campoNuevo"], "[true]")
        XCTAssertEqual(r.lineasIlegibles + r.registrosNoReconocidos, 0)
    }

    /// Informe con una línea rota, una vacía, un tipo y una categoría desconocidos, un campo nuevo
    /// y accesos sin cierre.
    func testInformeRaro() throws {
        let r = try LectorNDJSON().leer(datos: Apoyo.datos("raro.ndjson"))
        XCTAssertEqual(r.accesos.count, 40)
        XCTAssertEqual(r.red.count, 20)
        XCTAssertEqual(r.lineasIlegibles, 1)
        XCTAssertEqual(r.registrosNoReconocidos, 1)
        XCTAssertTrue(r.accesos.contains { $0.categoria == .otra("categoriaNueva") })
        XCTAssertEqual(r.red.filter { $0.extras["campoNuevo"] != nil }.count, 1)
        let sesiones = Sesiones.emparejar(r.accesos)
        XCTAssertEqual(sesiones.count, 21)
        XCTAssertEqual(sesiones.filter { $0.clase == .sinCierre }.count, 2)
    }

    /// Una exportación cortada a media línea conserva todo lo anterior.
    func testInformeCortado() throws {
        let r = try LectorNDJSON().leer(datos: Apoyo.datos("cortado.ndjson"))
        XCTAssertEqual(r.accesos.count, 123)
        XCTAssertEqual(r.red.count, 77)
        XCTAssertEqual(r.lineasIlegibles, 1)
    }
}
