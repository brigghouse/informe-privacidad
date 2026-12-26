import SwiftUI

/// Ayuda, fuentes, privacidad y borrar todo.
struct AjustesVista: View {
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
            List {
                Section(L("ajustes.seccion.entender")) {
                    NavigationLink(L("inicio.guia")) { GuiaVista { cerrar() } }
                        .accessibilityIdentifier("ajustes.guia")
                    NavigationLink(L("ajustes.quenodice")) {
                        TextoLargoVista(titulo: L("ajustes.quenodice"), parrafos: Textos.queNoDice)
                    }
                    .accessibilityIdentifier("ajustes.quenodice")
                    NavigationLink(L("ajustes.glosario")) {
                        TextoLargoVista(titulo: L("ajustes.glosario"), parrafos: Textos.glosario)
                    }
                    .accessibilityIdentifier("ajustes.glosario")
                }
                Section {
                    NavigationLink(L("ajustes.privacidad")) {
                        TextoLargoVista(titulo: L("ajustes.privacidad"), parrafos: Textos.privacidad)
                    }
                    .accessibilityIdentifier("ajustes.privacidad")
                    NavigationLink(L("ajustes.fuentes")) { FuentesVista() }
                        .accessibilityIdentifier("ajustes.fuentes")
                    FilaWeb(titulo: L("ajustes.politica"), direccion: Textos.direccionPolitica, id: "ajustes.politica")
                    FilaWeb(titulo: L("ajustes.soporte"), direccion: Textos.direccionSoporte, id: "ajustes.soporte")
                    FilaWeb(titulo: L("ajustes.codigo"), direccion: Textos.direccionCodigo, id: "ajustes.codigo")
                } header: {
                    Text(L("ajustes.seccion.sobre"))
                } footer: {
                    Text(version)
                }
                Section {
                    Button(L("ajustes.borrar"), role: .destructive) { confirmando = true }
                        .accessibilityIdentifier("ajustes.borrar")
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
                }
            }
            .navigationTitle(L("ajustes.titulo"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("comun.cerrar"), systemImage: "xmark") { cerrar() }
                        .botonDeBarra()
                        .accessibilityIdentifier("ajustes.cerrar")
                }
            }
        }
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
            HStack {
                Text(titulo)
                    .foregroundStyle(Color.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color(.tertiaryLabel))
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .accessibilityHint(L("ajustes.codigo.pista"))
        .accessibilityIdentifier(id)
    }
}

/// Textos largos que son listas de claves del catálogo de cadenas.
enum Textos {
    static let direccionCodigo = "https://github.com/brigghouse/informe-privacidad"
    /// Los mismos ficheros que lleva la app, sin restricciones: lo pide CC BY-SA 3.0 (sección 4.b).
    static let direccionListas = direccionCodigo + "/tree/main/Paquetes/Nucleo/Sources/Nucleo/Recursos"
    static let direccionApache = "https://www.apache.org/licenses/LICENSE-2.0"
    /// Carpeta `docs/` del repositorio, servida por GitHub Pages. App Review exige que la política
    /// se pueda abrir desde la app (directriz 5.1.1).
    private static let paginas = "https://brigghouse.github.io/informe-privacidad/"
    private static var enEspanol: Bool { Bundle.main.preferredLocalizations.first?.hasPrefix("es") ?? true }
    static var direccionPolitica: String { paginas + (enEspanol ? "privacidad.html" : "privacy.html") }
    static let direccionSoporte = paginas + "soporte.html"
    static let queNoDice = (1...6).map { "quenodice.\($0)" }
    static let privacidad = (1...5).map { "privacidad.\($0)" }
    static let glosario = [
        "dominio", "registrable", "rastreo", "senal", "apple", "lista", "catalogo", "web", "ndjson"
    ].map { "glosario." + $0 }
}

/// Pantalla de lectura: cada clave tiene su `.titulo` y su `.texto`.
struct TextoLargoVista: View {
    let titulo: String
    let parrafos: [String]

    var body: some View {
        List(parrafos, id: \.self) { clave in
            FilaTexto(titulo: L(clave + ".titulo"), detalle: L(clave + ".texto"))
        }
        .navigationTitle(titulo)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Fuentes de datos (leídas de `FUENTES.json` por el motor), recursos y sus licencias.
struct FuentesVista: View {
    @Environment(AlmacenInformes.self) private var almacen
    @State private var fuentes: [FuenteDatos] = []

    var body: some View {
        List {
            Section {
                FilaTexto(titulo: L("senal.apple"), detalle: L("fuentes.apple"))
                ForEach(fuentes) { fuente in
                    FilaTexto(titulo: fuente.nombre, detalle: detalle(fuente))
                        .textSelection(.enabled)
                }
            } header: {
                Text(L("fuentes.seccion.datos"))
            } footer: {
                Text(L("fuentes.listas"))
            }
            Section {
                FilaWeb(titulo: L("fuentes.listas.ver"), direccion: Textos.direccionListas, id: "fuentes.listas")
            }
            Section {
                FilaWeb(titulo: L("fuentes.icono"), direccion: Textos.direccionApache, id: "fuentes.icono")
            } header: {
                Text(L("fuentes.seccion.propio"))
            } footer: {
                Text(L("fuentes.propio"))
            }
        }
        .navigationTitle(L("ajustes.fuentes"))
        .navigationBarTitleDisplayMode(.inline)
        .task { fuentes = await almacen.fuentes() }
    }

    private func detalle(_ fuente: FuenteDatos) -> String {
        [
            L("fuentes.licencia", fuente.licencia),
            fuente.direccionLicencia,
            fuente.fecha.isEmpty ? "" : L("fuentes.fecha", fuente.fecha),
            fuente.dominios.map { Ln("fuentes.entradas", $0) } ?? "",
            fuente.atribucion,
            fuente.direccion
        ]
        .filter { !$0.isEmpty }
        .joined(separator: "\n")
    }
}
