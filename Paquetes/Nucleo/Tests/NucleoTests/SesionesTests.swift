import XCTest
@testable import Nucleo

final class SesionesTests: XCTestCase {
    let cal = Apoyo.calendario()

    func testEmparejaInicioYFin() {
        let s = Sesiones.emparejar(Apoyo.sesion("a", .camara, "2026-11-02T10:00:00+01:00", "2026-11-02T10:05:30+01:00"))
        XCTAssertEqual(s.count, 1)
        XCTAssertEqual(s[0].clase, .intervalo)
        XCTAssertEqual(s[0].duracion, 330)
        XCTAssertEqual(s[0].momento, Apoyo.fecha("2026-11-02T09:00:00Z"))
    }

    func testHuerfanos() {
        let s = Sesiones.emparejar([
            Apoyo.acceso("a", .microfono, "solo-inicio", .inicio, "2026-11-02T10:00:00Z"),
            Apoyo.acceso("a", .microfono, "solo-fin", .fin, "2026-11-02T11:00:00Z")
        ])
        XCTAssertEqual(s.map(\.clase), [.sinCierre, .instante])
        XCTAssertNil(s[0].duracion, "sin cierre registrado: duración desconocida")
        XCTAssertNil(s[0].fin)
        XCTAssertNil(s[1].inicio)
        XCTAssertNil(s[1].duracion)
        XCTAssertEqual(s[1].momento, Apoyo.fecha("2026-11-02T11:00:00Z"))
    }

    func testEventoEsUnInstante() {
        let s = Sesiones.emparejar([Apoyo.acceso("a", .fotos, "e", .instante, "2026-11-02T10:00:00Z"),
                                    Apoyo.acceso("a", .fotos, "e", .instante, "2026-11-02T10:00:09Z")])
        XCTAssertEqual(s.map(\.clase), [.instante, .instante], "dos eventos con el mismo id no se unen")
        XCTAssertEqual(s[0].duracion, 0)
        XCTAssertNotEqual(s[0].id, s[1].id)
    }

    func testDuplicados() {
        let par = Apoyo.sesion("a", .camara, "2026-11-02T10:00:00Z", "2026-11-02T10:01:00Z", id: "x")
        let evento = Apoyo.acceso("a", .fotos, "e", .instante, "2026-11-02T10:00:00Z")
        let s = Sesiones.emparejar(par + par + [evento, evento])
        XCTAssertEqual(s.count, 2)
        XCTAssertEqual(s.first { $0.categoria == .camara }?.duracion, 60)
    }

    func testOrdenInvertido() {
        // El fin aparece antes en el fichero.
        let par = Apoyo.sesion("a", .camara, "2026-11-02T10:00:00Z", "2026-11-02T10:01:00Z", id: "x")
        XCTAssertEqual(Sesiones.emparejar(par.reversed()), Sesiones.emparejar(par))
        // Las fechas vienen cruzadas: se intercambian y la duración no sale negativa.
        let cruzado = Sesiones.emparejar(Apoyo.sesion("a", .camara, "2026-11-02T10:01:00Z", "2026-11-02T10:00:00Z"))
        XCTAssertEqual(cruzado[0].duracion, 60)
        XCTAssertEqual(cruzado[0].inicio, Apoyo.fecha("2026-11-02T10:00:00Z"))
    }

    func testMismoIdentificadorEnAppsDistintasNoSeMezcla() {
        let s = Sesiones.emparejar([Apoyo.acceso("a", .camara, "x", .inicio, "2026-11-02T10:00:00Z"),
                                    Apoyo.acceso("b", .camara, "x", .fin, "2026-11-02T10:01:00Z")])
        XCTAssertEqual(s.map(\.clase), [.sinCierre, .instante])
    }

    func testOrdenCronologico() {
        let s = Sesiones.emparejar(Apoyo.sesion("a", .camara, "2026-11-03T10:00:00Z", "2026-11-03T10:01:00Z")
                                   + Apoyo.sesion("b", .fotos, "2026-11-02T10:00:00Z", "2026-11-02T10:01:00Z"))
        XCTAssertEqual(s.map(\.app), ["b", "a"])
    }

    func testCruzaMedianoche() {
        let s = Sesiones.emparejar(Apoyo.sesion("a", .microfono, "2026-11-05T23:40:00+01:00", "2026-11-06T00:25:00+01:00"))[0]
        XCTAssertEqual(s.duracion, 45 * 60)
        XCTAssertTrue(s.esDeMadrugada(cal))
        let tramos = s.tramosPorDia(cal)
        XCTAssertEqual(tramos.count, 2)
        XCTAssertEqual(tramos[0].dia, Apoyo.fecha("2026-11-05T00:00:00+01:00"))
        XCTAssertEqual(tramos[0].horaInicio, 23 + 40.0 / 60, accuracy: 0.001)
        XCTAssertEqual(tramos[0].horaFin, 24)
        XCTAssertEqual(tramos[1].dia, Apoyo.fecha("2026-11-06T00:00:00+01:00"))
        XCTAssertEqual(tramos[1].horaInicio, 0)
        XCTAssertEqual(tramos[1].horaFin, 25.0 / 60, accuracy: 0.001)
    }

    /// El 25 de octubre de 2026 a las 03:00 en Madrid el reloj vuelve a las 02:00.
    func testCambioDeHora() {
        let madrid = Apoyo.calendario("Europe/Madrid")
        let s = Sesiones.emparejar(Apoyo.sesion("a", .ubicacion, "2026-10-25T01:30:00+02:00", "2026-10-25T02:30:00+01:00"))[0]
        XCTAssertEqual(s.duracion, 2 * 3600, "de 01:30 CEST a 02:30 CET pasan dos horas reales")
        XCTAssertTrue(s.esDeMadrugada(madrid))
        let tramos = s.tramosPorDia(madrid)
        XCTAssertEqual(tramos.count, 1)
        XCTAssertEqual(tramos[0].horaInicio, 1.5, accuracy: 0.001)
        XCTAssertEqual(tramos[0].horaFin, 2.5, accuracy: 0.001)
        // Mediodía de ese día de 25 horas sigue siendo las 12.
        let tarde = Sesiones.emparejar(Apoyo.sesion("a", .ubicacion, "2026-10-25T12:00:00+01:00", "2026-10-25T18:00:00+01:00"))[0]
        XCTAssertEqual(tarde.tramosPorDia(madrid)[0].horaInicio, 12, accuracy: 0.001)
        XCTAssertFalse(tarde.esDeMadrugada(madrid))
    }

    func testMadrugada() {
        func sesion(_ inicio: String, _ fin: String) -> Sesion {
            Sesiones.emparejar(Apoyo.sesion("a", .camara, inicio, fin))[0]
        }
        XCTAssertTrue(sesion("2026-11-02T03:10:00+01:00", "2026-11-02T03:12:00+01:00").esDeMadrugada(cal))
        XCTAssertTrue(sesion("2026-11-02T05:59:59+01:00", "2026-11-02T06:10:00+01:00").esDeMadrugada(cal))
        XCTAssertFalse(sesion("2026-11-02T06:00:00+01:00", "2026-11-02T06:10:00+01:00").esDeMadrugada(cal))
        XCTAssertFalse(sesion("2026-11-02T22:00:00+01:00", "2026-11-02T23:59:00+01:00").esDeMadrugada(cal))
        XCTAssertFalse(sesion("2026-11-02T23:00:00+01:00", "2026-11-03T00:00:00+01:00").esDeMadrugada(cal),
                       "acabar a medianoche en punto no toca la madrugada")
        XCTAssertTrue(sesion("2026-11-02T23:00:00+01:00", "2026-11-03T08:00:00+01:00").esDeMadrugada(cal),
                      "empieza y acaba de día pero pasa por la noche")
        // La misma sesión de las 03:10 de Madrid no es de madrugada en Ciudad de México (20:10).
        XCTAssertFalse(sesion("2026-11-02T03:10:00+01:00", "2026-11-02T03:12:00+01:00")
            .esDeMadrugada(Apoyo.calendario("America/Mexico_City")))
    }
}
