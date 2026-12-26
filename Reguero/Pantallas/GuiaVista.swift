import SwiftUI

/// Cómo activar el informe en Ajustes, exportarlo y abrirlo aquí.
/// No cita rótulos literales de iOS que no se han podido comprobar en un iPhone.
struct GuiaVista: View {
    let alImportar: () -> Void

    var body: some View {
        List {
            Section {
                ForEach(1...4, id: \.self) { numero in
                    Label {
                        FilaTexto(titulo: L("guia.\(numero).titulo"), detalle: L("guia.\(numero).texto"))
                    } icon: {
                        Image(systemName: "\(numero).circle.fill")
                            .foregroundStyle(Color.tinte)
                            .accessibilityLabel(L("guia.paso", numero.formatted()))
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("guia.paso.\(numero)")
                }
            } footer: {
                Text(L("guia.aviso.desactivar"))
            }
            Section {
                Button(L("inicio.importar"), action: alImportar)
                    .accessibilityIdentifier("guia.importar")
            }
        }
        .navigationTitle(L("guia.titulo"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
