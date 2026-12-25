import SwiftUI

/// P12: exportar el resumen en Markdown y los datos en CSV con la hoja de compartir.
struct ExportarVista: View {
    @Environment(AlmacenInformes.self) private var almacen
    @Environment(\.dismiss) private var cerrar
    @State private var ficheros: [FicheroExportado] = []
    @State private var preparado = false

    var body: some View {
        NavigationStack {
            Lienzo {
                Aviso(tipo: .informativo, texto: L("exportar.aviso"))
                    .padding(.bottom, 16)
                if !preparado {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 88)
                } else if ficheros.isEmpty {
                    Text(L("exportar.nada"))
                        .tipo(.cuerpo)
                        .foregroundStyle(Color.tinta2)
                        .accessibilityIdentifier("exportar.nada")
                } else {
                    ForEach(ficheros) { fichero in
                        ShareLink(item: fichero.direccion) {
                            FilaNavegable {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(L("exportar." + fichero.formato.rawValue))
                                        .tipo(.cuerpoFuerte)
                                        .foregroundStyle(Color.tinta)
                                    Text(Formato.bytes(fichero.bytes))
                                        .tipo(.pie)
                                        .foregroundStyle(Color.tinta3)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("exportar." + fichero.formato.rawValue)
                    }
                }
            }
            .navigationTitle(L("exportar.titulo"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(L("comun.cerrar")) { cerrar() }
                        .accessibilityIdentifier("exportar.cerrar")
                }
            }
            .task {
                ficheros = await almacen.exportar()
                preparado = true
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("exportar")
    }
}
