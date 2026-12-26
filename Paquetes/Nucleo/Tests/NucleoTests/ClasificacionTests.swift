import XCTest
@testable import Nucleo

final class ClasificadorTests: XCTestCase {
    static let real = Result { try Clasificador.empaquetado() }
    var real: Clasificador { get throws { try ClasificadorTests.real.get() } }
    let c = Apoyo.clasificador

    func testDominioRegistrable() throws {
        XCTAssertEqual(c.registrable("a.b.c.com"), "c.com")
        XCTAssertEqual(c.registrable("c.com"), "c.com")
        XCTAssertEqual(c.registrable("a.b.ejemplo.co.uk"), "ejemplo.co.uk")
        XCTAssertEqual(c.registrable("co.uk"), "co.uk", "un sufijo público se devuelve tal cual")
        XCTAssertEqual(c.registrable("WWW.Ejemplo.COM"), "ejemplo.com", "mayúsculas")
        XCTAssertEqual(c.registrable("www.ejemplo.com."), "ejemplo.com", "punto final")
        XCTAssertEqual(c.registrable("  www.ejemplo.com \n"), "ejemplo.com")
        XCTAssertEqual(c.registrable("192.168.1.10"), "192.168.1.10", "IP literal")
        XCTAssertEqual(c.registrable("fe80::1"), "fe80::1")
        XCTAssertEqual(c.registrable(""), "", "dominio vacío")
        XCTAssertEqual(c.registrable("localhost"), "localhost")
        XCTAssertEqual(c.registrable("a.b.desconocido"), "b.desconocido", "regla por defecto")
        // Comodín y excepción de la lista.
        XCTAssertEqual(c.registrable("a.b.c.ck"), "b.c.ck")
        XCTAssertEqual(c.registrable("a.www.ck"), "www.ck")
        // La sección privada no se usa: los subdominios se agrupan bajo el servicio.
        XCTAssertEqual(c.registrable("a.privado.com"), "privado.com")
        XCTAssertEqual(c.registrable("a..com"), "a..com", "nombre mal formado: se deja como está")
    }

    func testListaDeSufijosReal() throws {
        let r = try real
        XCTAssertGreaterThan(r.sufijos.total, 5000)
        XCTAssertEqual(r.registrable("a.b.example.co.uk"), "example.co.uk")
        XCTAssertEqual(r.registrable("www.example.com.es"), "example.com.es")
        XCTAssertEqual(r.registrable("a.x.y.kobe.jp"), "x.y.kobe.jp", "*.kobe.jp: y.kobe.jp es sufijo público")
        XCTAssertEqual(r.registrable("city.kobe.jp"), "city.kobe.jp", "!city.kobe.jp")
        XCTAssertEqual(r.registrable("d1abc.cloudfront.net"), "cloudfront.net")
        XCTAssertEqual(r.registrable("googleads.g.doubleclick.net"), "doubleclick.net")
    }

    func testCandidatosNuncaLleganAlSufijoPublico() {
        XCTAssertEqual(c.candidatos("a.b.ejemplo.co.uk"), ["a.b.ejemplo.co.uk", "b.ejemplo.co.uk", "ejemplo.co.uk"])
        XCTAssertEqual(c.candidatos("ejemplo.com"), ["ejemplo.com"])
        XCTAssertEqual(c.candidatos("10.0.0.1"), ["10.0.0.1"])
        XCTAssertEqual(c.candidatos(""), [])
    }

    func testSenales() {
        XCTAssertEqual(c.senales(dominio: "limpio.test", marcadoPorApple: false), [])
        XCTAssertEqual(c.senales(dominio: "limpio.test", marcadoPorApple: true), [.apple])
        XCTAssertEqual(c.senales(dominio: "A.B.Rastreador.TEST.", marcadoPorApple: false), [.listaRastreo])
        XCTAssertEqual(c.senales(dominio: "x.anuncios.test", marcadoPorApple: true), [.apple, .listaPublicidad])
        XCTAssertEqual(c.senales(dominio: "sdk.analitica.test", marcadoPorApple: false),
                       [.catalogo(empresa: "Acme", servicio: "Acme Analytics", categoria: .analitica)])
        // Un subdominio listado no marca al dominio padre ni a sus hermanos.
        XCTAssertEqual(c.senales(dominio: "medidor.ejemplo.co.uk", marcadoPorApple: false), [.listaRastreo])
        XCTAssertEqual(c.senales(dominio: "ejemplo.co.uk", marcadoPorApple: false), [])
        XCTAssertEqual(c.senales(dominio: "otro.ejemplo.co.uk", marcadoPorApple: false), [])
        XCTAssertEqual(c.senales(dominio: "", marcadoPorApple: false), [])
    }

    func testQueCuentaComoRastreo() {
        XCTAssertTrue(Senal.apple.cuentaComoRastreo)
        XCTAssertTrue(Senal.listaRastreo.cuentaComoRastreo)
        XCTAssertTrue(Senal.listaPublicidad.cuentaComoRastreo)
        let rastrean: Set<CategoriaEmpresa> = [.analitica, .publicidad, .atribucion]
        for categoria in CategoriaEmpresa.allCases {
            XCTAssertEqual(Senal.catalogo(empresa: "e", servicio: "s", categoria: categoria).cuentaComoRastreo,
                           rastrean.contains(categoria), categoria.rawValue)
        }
        XCTAssertEqual([Senal.apple, .listaRastreo, .listaPublicidad,
                        .catalogo(empresa: "", servicio: "", categoria: .otros)].map(\.idFuente),
                       ["apple", "easyprivacy", "easylist", "catalogo"])
    }

    func testListaDeTexto() {
        let lista = Clasificador.lista("# comentario\r\nuno.test\r\n\n  dos.test  \n# otro\ntres.test")
        XCTAssertEqual(lista, ["uno.test", "dos.test", "tres.test"])
    }

    /// 20 dominios conocidos dan la señal esperada con las listas y el catálogo reales.
    func testVeinteDominiosConocidos() throws {
        let r = try real
        func tipos(_ dominio: String) -> [String] { r.senales(dominio: dominio, marcadoPorApple: false).map(\.clave) }
        func categoria(_ dominio: String) -> CategoriaEmpresa? { r.entradaCatalogo(dominio)?.categoria }

        XCTAssertEqual(categoria("app-measurement.com"), .analitica)
        XCTAssertEqual(categoria("graph.facebook.com"), .social, "la Graph API también sirve para iniciar sesión")
        XCTAssertEqual(categoria("app-analytics-services.com"), .analitica)
        for mixto in ["storage.googleapis.com", "www.facebook.com", "gateway.icloud.com", "d1abc.cloudfront.net",
                      "www.googletagmanager.com", "gspe1-ssl.ls.apple.com", "www.google.com"] {
            XCTAssertFalse(categoria(mixto)?.cuentaComoRastreo ?? false, "\(mixto): el dueño solo no lo hace rastreo")
        }
        XCTAssertEqual(categoria("www.facebook.com"), .social, "gana el sufijo más largo del catálogo")
        XCTAssertEqual(categoria("googleads.g.doubleclick.net"), .publicidad)
        XCTAssertEqual(categoria("conversions.appsflyer.com"), .atribucion)
        XCTAssertEqual(categoria("app.adjust.com"), .atribucion)
        XCTAssertEqual(categoria("api2.branch.io"), .atribucion)
        XCTAssertEqual(categoria("api.onesignal.com"), .notificaciones)
        XCTAssertEqual(categoria("api.stripe.com"), .pagos)
        XCTAssertEqual(categoria("api.mapbox.com"), .mapas)
        XCTAssertEqual(categoria("gateway.icloud.com"), .apple)
        XCTAssertEqual(categoria("d1abc.cloudfront.net"), .infraestructura)
        XCTAssertEqual(categoria("config.unityads.unity3d.com"), .publicidad)
        XCTAssertEqual(categoria("cdp.cloud.unity3d.com"), .otros)
        XCTAssertNil(categoria("www.example.com"))

        XCTAssertEqual(tipos("api.mixpanel.com"), ["listaRastreo", "catalogo"])
        XCTAssertEqual(tipos("sb.scorecardresearch.com"), ["listaRastreo", "catalogo"])
        XCTAssertEqual(tipos("c.amazon-adsystem.com"), ["listaPublicidad", "catalogo"])
        XCTAssertEqual(tipos("ib.adnxs.com"), ["listaPublicidad", "catalogo"])
        XCTAssertEqual(tipos("app-measurement.com"), ["catalogo"],
                       "EasyPrivacy no lo trae como dominio: por eso existe el catálogo")
        XCTAssertEqual(tipos("gateway.icloud.com"), ["catalogo"])
        XCTAssertEqual(tipos("www.example.com"), [])
    }

    func testCatalogo() throws {
        let entradas = try Clasificador.catalogoEmpaquetado()
        XCTAssertGreaterThanOrEqual(entradas.count, 120)
        XCTAssertEqual(Set(entradas.map(\.sufijo)).count, entradas.count, "sin sufijos duplicados")
        let r = try real
        for e in entradas {
            XCTAssertTrue(e.fuente.hasPrefix("https://"), "\(e.sufijo): toda entrada lleva su fuente")
            XCTAssertFalse(e.empresa.isEmpty || e.servicio.isEmpty, e.sufijo)
            XCTAssertEqual(e.sufijo, r.normalizar(e.sufijo), "\(e.sufijo): en minúsculas y sin punto final")
            XCTAssertNotNil(e.revisado.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression), e.sufijo)
            XCTAssertNotEqual(r.sufijos.registrable(e.sufijo), "", e.sufijo)
            XCTAssertTrue(e.sufijo.contains("."), "\(e.sufijo): nunca un sufijo público solo")
        }
        let empresas = Set(entradas.map(\.empresa))
        for obligatoria in ["Google", "Meta", "AppsFlyer", "Adjust", "Branch", "Amplitude", "Mixpanel", "Braze",
                            "OneSignal", "Sentry", "Datadog", "New Relic", "AppLovin", "Unity", "Chartboost",
                            "InMobi", "ByteDance", "Snap", "X", "Microsoft", "Amazon", "Kochava", "Singular",
                            "Yahoo", "RevenueCat", "Stripe", "Adyen", "Cloudflare", "Akamai", "Fastly", "Apple"] {
            XCTAssertTrue(empresas.contains(obligatoria), obligatoria)
        }
    }

    func testListasYFuentesEmpaquetadas() throws {
        let t = try real.tamanos
        XCTAssertGreaterThan(t.rastreo, 30_000)
        XCTAssertGreaterThan(t.publicidad, 30_000)
        XCTAssertNotNil(Fuentes.versionListas.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression))
        let fuentes = Fuentes.todas()
        XCTAssertEqual(fuentes.map(\.id), ["apple", "easyprivacy", "easylist", "psl", "catalogo"])
        for id in ["easyprivacy", "easylist"] {
            let f = try XCTUnwrap(Fuentes.fuente(id))
            XCTAssertEqual(f.licencia, "CC BY-SA 3.0")
            XCTAssertTrue(f.atribucion.contains("The EasyList authors"), "la licencia exige atribución")
            XCTAssertEqual(f.sha256?.count, 64)
        }
        XCTAssertEqual(Fuentes.fuente("easyprivacy")?.entradas, t.rastreo)
        XCTAssertEqual(Fuentes.fuente("easylist")?.entradas, t.publicidad)
        XCTAssertEqual(Fuentes.fuente("catalogo")?.entradas, t.catalogo)
        XCTAssertEqual(Fuentes.fuente("psl")?.licencia, "MPL-2.0")
        // La atribución viaja también dentro de cada fichero.
        for nombre in ["rastreo", "publicidad"] {
            let cabecera = try Recursos.texto(nombre, "txt").prefix(600)
            XCTAssertTrue(cabecera.contains("The EasyList authors"))
            XCTAssertTrue(cabecera.contains("creativecommons.org/licenses/by-sa/3.0"))
        }
        XCTAssertTrue(try Recursos.texto("sufijos", "txt").hasPrefix("// This Source Code Form is subject to the terms of the Mozilla Public"))
    }

    func testNombresDeApps() {
        let n = NombresApps(conocidas: ["com.apple.mobilesafari": "Safari"], alias: ["com.example.juego": "Mi juego", "com.example.vacio": "  "])
        XCTAssertEqual(n.nombre("com.example.juego"), "Mi juego", "el alias manda")
        XCTAssertEqual(n.nombre("com.apple.mobilesafari"), "Safari")
        XCTAssertEqual(n.nombre("com.apple.MobileSafari"), "Safari", "sin distinguir mayúsculas")
        XCTAssertEqual(n.nombre("com.example.linterna"), "Linterna")
        let ingles = NombresApps.empaquetado(alias: ["com.example.notas": "Mi app"], idioma: .en)
        XCTAssertEqual(ingles.nombre("com.example.linterna"), "Flashlight")
        XCTAssertEqual(ingles.nombre("com.apple.mobileslideshow"), "Photos")
        XCTAssertEqual(ingles.nombre("com.example.notas"), "Mi app", "el alias manda")
        XCTAssertEqual(n.nombre("com.example.vacio"), "Vacio", "un alias en blanco no cuenta")
        XCTAssertEqual(n.nombre("suelto"), "Suelto")
        XCTAssertEqual(n.nombre(""), "")
        let empaquetado = NombresApps.empaquetado()
        XCTAssertEqual(empaquetado.nombre("com.apple.mobilesafari"), "Safari")
        XCTAssertEqual(empaquetado.nombre("net.whatsapp.WhatsApp"), "WhatsApp")
    }
}

/// El paquete no usa la red. Esta prueba falla si aparece una API de red en el código.
final class SinRedTests: XCTestCase {
    func testElCodigoDelNucleoNoUsaLaRed() throws {
        let fuentes = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/Nucleo")
        let prohibido = ["URLSession", "import Network", "WKWebView", "NWConnection", "CFNetwork",
                         "URLRequest", "import WebKit", "Data(contentsOf: URL(string"]
        var revisados = 0
        let recorrido = try XCTUnwrap(FileManager.default.enumerator(at: fuentes, includingPropertiesForKeys: nil))
        for caso in recorrido {
            guard let url = caso as? URL, url.pathExtension == "swift" else { continue }
            let texto = try String(contentsOf: url, encoding: .utf8)
            revisados += 1
            for palabra in prohibido {
                XCTAssertFalse(texto.contains(palabra), "\(url.lastPathComponent) usa \(palabra)")
            }
        }
        XCTAssertGreaterThan(revisados, 8)
    }
}
