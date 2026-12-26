import SwiftUI

/// P13: glosario, qué no dice el informe, fuentes y licencias, privacidad y borrar todo.
struct AjustesVista: View {
    enum Destino: Hashable {
        case glosario, queNoDice, fuentes, privacidad, guia
    }

    @Environment(AlmacenInformes.self) private var almacen
    @Environment(\.dismiss) private var cerrar
    @State private var confirmando = false

    private var version: String {
        let numero = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let compilacion = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        return L("ajustes.version", numero, compilacion)
    }

    var body: some View {
        NavigationStack {
            Lienzo {
                Seccion(L("ajustes.seccion.entender")) {
                    enlace(L("ajustes.glosario"), .glosario, id: "ajustes.glosario")
                    enlace(L("ajustes.quenodice"), .queNoDice, id: "ajustes.quenodice")
                    enlace(L("inicio.guia"), .guia, id: "ajustes.guia")
                    Button {
                        cerrar()
                        almacen.marcarBienvenida(vista: false)
                    } label: {
                        FilaNavegable { texto(L("ajustes.bienvenida")) }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("ajustes.bienvenida")
                }
                Seccion(L("ajustes.seccion.sobre")) {
                    enlace(L("ajustes.fuentes"), .fuentes, id: "ajustes.fuentes")
                    enlace(L("ajustes.privacidad"), .privacidad, id: "ajustes.privacidad")
                    FilaWeb(titulo: L("ajustes.politica"), direccion: Textos.direccionPolitica, id: "ajustes.politica")
                    FilaWeb(titulo: L("ajustes.soporte"), direccion: Textos.direccionSoporte, id: "ajustes.soporte")
                    FilaWeb(titulo: L("ajustes.codigo"), direccion: Textos.direccionCodigo, id: "ajustes.codigo")
                }
                Enlace(titulo: L("ajustes.borrar"), id: "ajustes.borrar", color: .oxido) {
                    confirmando = true
                }
                // Anclado al botón: en iOS 26 sale como globo desde la vista que lo lleva.
                .confirmationDialog(L("ajustes.borrar"), isPresented: $confirmando, titleVisibility: .visible) {
                    Button(L("ajustes.borrar.confirmar"), role: .destructive) {
                        Task {
                            await almacen.borrarTodo()
                            cerrar()
                        }
                    }
                    .accessibilityIdentifier("ajustes.borrar.confirmar")
                    Button(L("comun.cancelar"), role: .cancel) {}
                } message: {
                    Text(Ln("ajustes.borrar.texto", almacen.indice.count))
                }
                .padding(.top, 16)
                Text(version)
                    .tipo(.pie)
                    .foregroundStyle(Color.tinta3)
                    .padding(.top, 8)
            }
            .navigationTitle(L("ajustes.titulo"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(L("comun.cerrar")) { cerrar() }
                        .accessibilityIdentifier("ajustes.cerrar")
                }
            }
            .navigationDestination(for: Destino.self) { destino in
                switch destino {
                case .glosario:
                    GlosarioVista()
                case .queNoDice:
                    TextoLargoVista(titulo: L("ajustes.quenodice"), id: "quenodice", parrafos: Textos.queNoDice)
                case .fuentes:
                    FuentesVista()
                case .privacidad:
                    TextoLargoVista(titulo: L("ajustes.privacidad"), id: "privacidad", parrafos: Textos.privacidad)
                case .guia:
                    GuiaVista {
                        cerrar()
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ajustes")
    }

    private func texto(_ valor: String) -> some View {
        Text(valor)
            .tipo(.cuerpo)
            .foregroundStyle(Color.tinta)
            .multilineTextAlignment(.leading)
    }

    private func enlace(_ titulo: String, _ destino: Destino, id: String) -> some View {
        NavigationLink(value: destino) {
            FilaNavegable { texto(titulo) }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}

/// Fila que abre una página en Safari: es la única salida a internet, y solo si se toca.
struct FilaWeb: View {
    let titulo: String
    let direccion: String
    let id: String
    @Environment(\.openURL) private var abrir

    var body: some View {
        Button {
            if let url = URL(string: direccion) { abrir(url) }
        } label: {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Text(titulo)
                        .tipo(.cuerpo)
                        .foregroundStyle(Color.tinta)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.tinta3)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, 12)
                .frame(minHeight: Medida.filaMinima)
                Separador()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(L("ajustes.codigo.pista"))
        .accessibilityIdentifier(id)
    }
}

/// Textos largos que son listas de claves del catálogo de cadenas.
enum Textos {
    static let direccionCodigo = "https://github.com/brigghouse/informe-privacidad"
    /// Los mismos ficheros que lleva la app, sin restricciones: lo pide CC BY-SA 3.0 (sección 4.b).
    static let direccionListas = direccionCodigo + "/tree/main/Paquetes/Nucleo/Sources/Nucleo/Recursos"
    /// Carpeta `docs/` del repositorio, servida por GitHub Pages. App Review exige que la política
    /// se pueda abrir desde la app (directriz 5.1.1).
    private static let paginas = "https://brigghouse.github.io/informe-privacidad/"
    private static var enEspanol: Bool { Bundle.main.preferredLocalizations.first?.hasPrefix("es") ?? true }
    static var direccionPolitica: String { paginas + (enEspanol ? "privacidad.html" : "privacy.html") }
    static let direccionSoporte = paginas + "soporte.html"
    static let queNoDice = (1...6).map { "quenodice.\($0)" }
    static let privacidad = (1...5).map { "privacidad.\($0)" }
    static let glosario = [
        "dominio", "registrable", "rastreo", "senal", "apple", "lista", "catalogo", "sesion",
        "madrugada", "web", "ndjson"
    ]
}

/// Pantalla de lectura: párrafos con título opcional (`clave.titulo`) y texto (`clave.texto`).
struct TextoLargoVista: View {
    let titulo: String
    let id: String
    let parrafos: [String]

    var body: some View {
        Lienzo {
            ForEach(parrafos, id: \.self) { clave in
                VStack(alignment: .leading, spacing: 6) {
                    Text(L(clave + ".titulo"))
                        .tipo(.titular)
                        .foregroundStyle(Color.tinta)
                        .accessibilityAddTraits(.isHeader)
                    Text(L(clave + ".texto"))
                        .tipo(.cuerpo)
                        .foregroundStyle(Color.tinta)
                }
                .padding(.bottom, 24)
            }
        }
        .navigationTitle(titulo)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(id)
    }
}

struct GlosarioVista: View {
    var body: some View {
        Lienzo {
            ForEach(Textos.glosario, id: \.self) { termino in
                VStack(alignment: .leading, spacing: 6) {
                    Text(L("glosario." + termino + ".termino"))
                        .tipo(.titular)
                        .foregroundStyle(Color.tinta)
                        .accessibilityAddTraits(.isHeader)
                    Text(L("glosario." + termino + ".definicion"))
                        .tipo(.cuerpo)
                        .foregroundStyle(Color.tinta)
                }
                .padding(.bottom, 24)
            }
        }
        .navigationTitle(L("ajustes.glosario"))
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("glosario")
    }
}

/// Fuentes de datos (leídas de `FUENTES.json` por el motor), tipografías y sus licencias.
struct FuentesVista: View {
    @Environment(AlmacenInformes.self) private var almacen
    @State private var fuentes: [FuenteDatos] = []
    @State private var licencia: LicenciaTexto?

    struct LicenciaTexto: Identifiable {
        let id: String
        let texto: String
    }

    private static let tipografias = [
        ("Atkinson Hyperlegible Next", "OFL-AtkinsonHyperlegibleNext",
         "Copyright 2020-2024 The Atkinson Hyperlegible Next Project Authors"),
        ("Atkinson Hyperlegible Mono", "OFL-AtkinsonHyperlegibleMono",
         "Copyright 2020-2024 The Atkinson Hyperlegible Mono Project Authors")
    ]

    var body: some View {
        Lienzo {
            Text(L("fuentes.entrada"))
                .tipo(.cuerpo)
                .foregroundStyle(Color.tinta2)
                .padding(.bottom, 24)

            Seccion(L("fuentes.seccion.datos")) {
                bloque(nombre: L("senal.apple"), lineas: [L("fuentes.apple")])
                if fuentes.isEmpty {
                    Text(L("fuentes.datos.pendiente"))
                        .tipo(.nota)
                        .foregroundStyle(Color.tinta2)
                        .padding(.bottom, 12)
                }
                ForEach(fuentes) { fuente in
                    bloque(
                        nombre: fuente.nombre,
                        lineas: [
                            L("fuentes.licencia", fuente.licencia),
                            fuente.direccionLicencia,
                            fuente.fecha.isEmpty ? "" : L("fuentes.fecha", fuente.fecha),
                            fuente.dominios.map { Ln("fuentes.entradas", $0) } ?? "",
                            fuente.atribucion,
                            fuente.direccion
                        ]
                    )
                }
                Text(L("fuentes.listas"))
                    .tipo(.nota)
                    .foregroundStyle(Color.tinta2)
                    .accessibilityIdentifier("fuentes.listas.texto")
                FilaWeb(titulo: L("fuentes.listas.ver"), direccion: Textos.direccionListas, id: "fuentes.listas")
            }

            Seccion(L("fuentes.seccion.tipografias")) {
                ForEach(FuentesVista.tipografias, id: \.0) { tipografia in
                    bloque(nombre: tipografia.0, lineas: [L("fuentes.licencia", "SIL Open Font License 1.1"), tipografia.2])
                    Enlace(titulo: L("fuentes.ver.licencia"), id: "fuentes.licencia." + tipografia.1) {
                        licencia = LicenciaTexto(id: tipografia.1, texto: FuentesVista.leer(tipografia.1))
                    }
                    .padding(.bottom, 12)
                }
            }

            Seccion(L("fuentes.seccion.propio")) {
                Text(L("fuentes.propio"))
                    .tipo(.cuerpo)
                    .foregroundStyle(Color.tinta)
            }
        }
        .navigationTitle(L("ajustes.fuentes"))
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("fuentes")
        .task {
            fuentes = await almacen.fuentes()
        }
        .sheet(item: $licencia) { elegida in
            NavigationStack {
                ScrollView {
                    Text(verbatim: elegida.texto)
                        .tipo(.dominioPie)
                        .foregroundStyle(Color.tinta)
                        .textSelection(.enabled)
                        .padding(Medida.margen)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(Color.fondo)
                .navigationTitle(L("fuentes.ver.licencia"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(L("comun.cerrar")) { licencia = nil }
                    }
                }
            }
        }
    }

    private static func leer(_ recurso: String) -> String {
        guard let direccion = Bundle.main.url(forResource: recurso, withExtension: "txt"),
              let texto = try? String(contentsOf: direccion, encoding: .utf8)
        else { return "SIL Open Font License 1.1 — https://openfontlicense.org" }
        return texto
    }

    private func bloque(nombre: String, lineas: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(nombre)
                .tipo(.titular)
                .foregroundStyle(Color.tinta)
            ForEach(lineas.filter { !$0.isEmpty }, id: \.self) { linea in
                Text(linea)
                    .tipo(.nota)
                    .foregroundStyle(Color.tinta2)
            }
        }
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
