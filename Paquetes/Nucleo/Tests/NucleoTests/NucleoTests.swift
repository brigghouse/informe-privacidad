import XCTest
@testable import Nucleo

final class NucleoTests: XCTestCase {
    func testElTipoDeDocumentoTerminaEnLaExtensionDelInforme() {
        XCTAssertEqual(Nucleo.extensionInforme, "ndjson")
        XCTAssertTrue(Nucleo.tipoDocumento.hasSuffix("." + Nucleo.extensionInforme))
    }
}
