import XCTest
@testable import Nucleo

final class AlmacenFicherosTests: XCTestCase {
    var almacen: AlmacenFicheros!

    override func setUp() {
        almacen = AlmacenFicheros(directorio: Apoyo.temporal().appendingPathComponent("Informes"))
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: almacen.directorio.deletingLastPathComponent())
    }

    private func informe(_ importado: String, ejemplo: Bool = false) throws -> Informe {
        Informe(lectura: try LectorNDJSON().leer(datos: Apoyo.datos("sucio.ndjson")),
                nombreFichero: "sucio \(importado).ndjson", esEjemplo: ejemplo,
                importado: Apoyo.fecha(importado), versionListas: "2026-12-25")
    }

    func testIdaYVuelta() throws {
        XCTAssertEqual(almacen.listar(), [], "sin carpeta todavía no hay informes ni error")
        let original = try informe("2026-11-09T09:00:00Z", ejemplo: true)
        try almacen.guardar(original)
        let leido = try almacen.cargar(original.id)
        XCTAssertEqual(leido, original, "categoría desconocida, extras, fechas con milisegundos…")
        XCTAssertEqual(leido.lectura.accesos[2].categoria, .otra("bluetooth"))
        XCTAssertEqual(almacen.listar(), [original.resumen])
        XCTAssertEqual(original.resumen.apps, 1)
        XCTAssertEqual(original.desde, Apoyo.fecha("2021-06-06T16:15:59Z"))
        XCTAssertEqual(original.hasta, Apoyo.fecha("2026-11-02T12:00:00Z"))
    }

    func testListarOrdenaYGuardarDosVecesNoDuplica() throws {
        let viejo = try informe("2026-11-01T09:00:00Z")
        var nuevo = try informe("2026-11-09T09:00:00Z")
        try almacen.guardar(viejo)
        try almacen.guardar(nuevo)
        nuevo.nombreFichero = "renombrado.ndjson"
        try almacen.guardar(nuevo)
        XCTAssertEqual(almacen.listar().map(\.id), [nuevo.id, viejo.id], "el más reciente primero")
        XCTAssertEqual(almacen.listar().first?.nombreFichero, "renombrado.ndjson")
    }

    func testBorrarUnoYBorrarTodo() throws {
        let a = try informe("2026-11-01T09:00:00Z"), b = try informe("2026-11-02T09:00:00Z")
        try almacen.guardar(a)
        try almacen.guardar(b)
        try almacen.borrar(a.id)
        try almacen.borrar(a.id)
        XCTAssertEqual(almacen.listar().map(\.id), [b.id])
        XCTAssertThrowsError(try almacen.cargar(a.id)) { XCTAssertEqual($0 as? ErrorAlmacen, .noExiste(a.id)) }
        try almacen.borrarTodo()
        try almacen.borrarTodo()
        XCTAssertEqual(almacen.listar(), [])
        XCTAssertFalse(FileManager.default.fileExists(atPath: almacen.directorio.path))
        try almacen.guardar(a)
        XCTAssertEqual(almacen.listar().map(\.id), [a.id], "se puede volver a guardar tras borrar todo")
    }

    func testIndiceCorruptoNoBloquea() throws {
        let a = try informe("2026-11-01T09:00:00Z"), b = try informe("2026-11-02T09:00:00Z")
        try almacen.guardar(a)
        try almacen.guardar(b)
        let indice = almacen.directorio.appendingPathComponent("indice.json")
        try Data("{esto no es json".utf8).write(to: indice)
        XCTAssertEqual(almacen.listar().map(\.id), [b.id, a.id], "se reconstruye leyendo los ficheros")
        XCTAssertNotNil(try? JSONDecoder().decode([ResumenInforme].self, from: Data(contentsOf: indice)),
                        "y el índice queda reparado")
        // Índice borrado.
        try FileManager.default.removeItem(at: indice)
        XCTAssertEqual(almacen.listar().count, 2)
        // Un informe ilegible se omite y el resto sigue.
        try Data("basura".utf8).write(to: almacen.url(a.id))
        try FileManager.default.removeItem(at: indice)
        XCTAssertEqual(almacen.listar().map(\.id), [b.id])
        XCTAssertThrowsError(try almacen.cargar(a.id)) { XCTAssertEqual($0 as? ErrorAlmacen, .ilegible(a.id)) }
        // Un índice que nombra un fichero que ya no está.
        try almacen.guardar(a)
        try FileManager.default.removeItem(at: almacen.url(b.id))
        XCTAssertEqual(almacen.listar().map(\.id), [a.id])
    }

    func testFicherosFueraDeLaCopiaYProtegidos() throws {
        let a = try informe("2026-11-01T09:00:00Z")
        try almacen.guardar(a)
        XCTAssertTrue(FileManager.default.fileExists(atPath: almacen.url(a.id).path))
        XCTAssertEqual(almacen.url(a.id).lastPathComponent, a.id.uuidString + ".json")
        #if canImport(Darwin)
        XCTAssertTrue(almacen.excluidoDeLaCopia(a.id), "contiene dominios visitados: no va a la copia")
        let carpeta = try almacen.directorio.resourceValues(forKeys: [.isExcludedFromBackupKey])
        XCTAssertEqual(carpeta.isExcludedFromBackup, true)
        #endif
        #if os(iOS)
        let atributos = try FileManager.default.attributesOfItem(atPath: almacen.url(a.id).path)
        XCTAssertEqual(atributos[.protectionKey] as? FileProtectionType, .complete)
        #endif
    }
}

final class ExportadorTests: XCTestCase {
    func testCamposCSV() {
        XCTAssertEqual(Exportador.campo("simple.test"), "simple.test")
        XCTAssertEqual(Exportador.campo("Acme, Inc."), "\"Acme, Inc.\"")
        XCTAssertEqual(Exportador.campo("dice \"hola\""), "\"dice \"\"hola\"\"\"")
        XCTAssertEqual(Exportador.campo("dos\nlíneas"), "\"dos\nlíneas\"")
        XCTAssertEqual(Exportador.campo("dos\r\nlíneas"), "\"dos\r\nlíneas\"")
        XCTAssertEqual(Exportador.campo(""), "")
        // Una hoja de cálculo ejecutaría esto como fórmula.
        XCTAssertEqual(Exportador.campo("=HYPERLINK(\"http://x\",\"y\")"), "\"'=HYPERLINK(\"\"http://x\"\",\"\"y\"\")\"")
        XCTAssertEqual(Exportador.campo("+1"), "'+1")
        XCTAssertEqual(Exportador.campo("-1"), "'-1")
        XCTAssertEqual(Exportador.campo("@cmd"), "'@cmd")
        XCTAssertEqual(Exportador.csv([["a", "b"], ["1", "x,y"]]), "a,b\r\n1,\"x,y\"\r\n")
    }

    func testCSVDeDominiosConComasYComillas() {
        var raro = Apoyo.red("com.example.app", "sdk.analitica.test", veces: 5, apple: true, contexto: "web \"rara\", s.a.")
        raro.dueno = "Acme, \"Inc\""
        let a = Apoyo.analisis(red: [raro, Apoyo.red("otra", "sdk.analitica.test", veces: 9), Apoyo.red("otra", "limpio.test")])
        let lineas = Exportador.csvDominios(a).components(separatedBy: "\r\n")
        XCTAssertEqual(lineas.count, 5, "cabecera, 3 filas y el salto final")
        XCTAssertEqual(lineas[0], "dominio,dominio_registrable,app,nombre_app,veces,veces_iniciadas_por_usuario,primera,ultima,rastreo,senales,empresa,servicio,categoria,dueno_segun_apple,webs")
        XCTAssertEqual(lineas[1], "sdk.analitica.test,analitica.test,otra,Otra,9,0,2026-11-02T10:00:00Z,2026-11-03T10:00:00Z,1,apple;catalogo,Acme,Acme Analytics,analitica,\"Acme, \"\"Inc\"\"\",\"web \"\"rara\"\", s.a.\"")
        XCTAssertTrue(lineas[2].hasPrefix("sdk.analitica.test,analitica.test,com.example.app,App,5,5,"))
        XCTAssertEqual(lineas[3], "limpio.test,limpio.test,otra,Otra,1,0,2026-11-02T10:00:00Z,2026-11-03T10:00:00Z,0,,,,,,")
        XCTAssertEqual(lineas[4], "")
    }

    func testCSVDeAccesos() {
        let a = Apoyo.analisis(accesos: Apoyo.sesion("com.example.app", .microfono, "2026-11-02T03:10:00+01:00", "2026-11-02T03:12:30+01:00")
                               + [Apoyo.acceso("com.example.app", .otra("bluetooth"), "x", .inicio, "2026-11-02T12:00:00+01:00")])
        let lineas = Exportador.csvAccesos(a, calendario: Apoyo.calendario()).components(separatedBy: "\r\n")
        XCTAssertEqual(lineas[0], "app,nombre_app,categoria,clase,inicio,fin,duracion_segundos,de_madrugada,emisor")
        XCTAssertEqual(lineas[1], "com.example.app,App,microphone,intervalo,2026-11-02T02:10:00Z,2026-11-02T02:12:30Z,150,1,")
        XCTAssertEqual(lineas[2], "com.example.app,App,bluetooth,sinCierre,2026-11-02T11:00:00Z,,,0,")
    }

    func testMarkdownEnLosDosIdiomas() throws {
        let a = try AnalisisDelEjemploTests.analisis.get()
        let es = Exportador.markdown(a, idioma: .es, calendario: Apoyo.calendario())
        XCTAssertTrue(es.hasPrefix("# Resumen del informe de privacidad de las apps\n"))
        XCTAssertTrue(es.contains("**Informe de ejemplo.**"))
        XCTAssertTrue(es.contains("Periodo: 2026-11-02 – 2026-11-08"))
        XCTAssertTrue(es.contains("- Apps: 14"))
        XCTAssertTrue(es.contains("- Accesos a sensores y datos: 302"))
        XCTAssertTrue(es.contains("- Dominios contactados: 27 (66 nombres de host)"))
        XCTAssertTrue(es.contains("- Dominios con alguna señal de rastreo: 15 (17 nombres de host)"))
        XCTAssertTrue(es.contains("- Linterna (`com.example.linterna`): 9 de 11"))
        XCTAssertTrue(es.contains("- Ubicación: 162 accesos"))
        XCTAssertTrue(es.contains("1 de madrugada"))
        XCTAssertTrue(es.contains("- Videollamadas: una sesión de micrófono de 45 minutos."))
        XCTAssertTrue(es.contains("- 6 apps contactaron con `app-measurement.com`."))
        XCTAssertTrue(es.contains("Catálogo propio de Reguero [CC0-1.0]"), "la fuente viaja con lo exportado")
        XCTAssertTrue(es.contains("no sabemos más de él"))
        XCTAssertFalse(es.contains("BY-SA"))
        let en = Exportador.markdown(a, idioma: .en, calendario: Apoyo.calendario())
        XCTAssertTrue(en.hasPrefix("# App Privacy Report summary\n"))
        XCTAssertTrue(en.contains("- Domains with a tracking signal: 15 (17 host names)"))
        XCTAssertTrue(en.contains("- Location: 162 accesses"))
        XCTAssertTrue(en.contains("we know nothing more about it"))
        XCTAssertTrue(en.contains("- Videollamadas: a microphone session of 45 minutes."))
        for texto in [es, en] {
            for prohibida in ["seguro", "peligros", "malware", "espía", "safe", "dangerous", "spy"] {
                XCTAssertFalse(texto.lowercased().contains(prohibida), prohibida)
            }
        }
    }

    func testMarkdownNoSeRompeConNombresRaros() {
        let nombres = NombresApps(conocidas: [:], alias: ["app": "Mi `app`\n# título *falso*"])
        let informe = Informe(lectura: ResultadoLectura(red: (0..<3).map { Apoyo.red("app", "s\($0).rastreador.test") }),
                              nombreFichero: "x", esEjemplo: false, versionListas: "v")
        let a = Analizador.analizar(informe, clasificador: Apoyo.clasificador, nombres: nombres, calendario: Apoyo.calendario())
        let md = Exportador.markdown(a, idioma: .es, calendario: Apoyo.calendario())
        XCTAssertFalse(md.contains("# título"))
        XCTAssertFalse(md.contains("*falso*"))
        XCTAssertTrue(md.contains("Mi  app"))
        XCTAssertFalse(md.contains("Informe de ejemplo"))
    }
}
