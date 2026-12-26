import SwiftUI

/// Exportar el resumen en Markdown y los datos en CSV con la hoja de compartir.
struct ExportarVista: View {
    @Environment(AlmacenInformes.self) private var almacen
    @Environment(\.dismiss) private var cerrar
    @State private var ficheros: [FicheroExportado] = []
    @State private var preparado = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if !preparado {
                        ProgressView().frame(maxWidth: .infinity)
                    } else if ficheros.isEmpty {
                        Text(L("exportar.nada")).foregroundStyle(.secondary)
                    }
                    ForEach(ficheros) { fichero in
                        ShareLink(item: fichero.direccion) {
                            LabeledContent {
                                Text(Formato.bytes(fichero.bytes))
                            } label: {
                                Label(
                                    L("exportar." + fichero.formato.rawValue),
                                    systemImage: fichero.formato == .resumenMarkdown ? "doc.text" : "tablecells"
                                )
                                .foregroundStyle(Color.primary, Color.tinte)
                            }
                        }
                        .accessibilityIdentifier("exportar." + fichero.formato.rawValue)
                    }
                } footer: {
                    Text(L("exportar.aviso"))
                }
            }
            .navigationTitle(L("exportar.titulo"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("comun.cerrar"), systemImage: "xmark") { cerrar() }
                        .accessibilityIdentifier("exportar.cerrar")
                }
            }
            .task {
                ficheros = await almacen.exportar()
                preparado = true
            }
        }
    }
}
