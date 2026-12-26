import SwiftUI

/// Cómo activar el informe en Ajustes, exportarlo y abrirlo aquí.
/// No cita rótulos literales de iOS que no se han podido comprobar en un iPhone.
struct GuiaVista: View {
    let alImportar: () -> Void

    var body: some View {
        List {
            Section {
                ForEach(1...4, id: \.self) { numero in
                    FilaSimbolo(simbolo: "\(numero).circle.fill") {
                        FilaTexto(titulo: L("guia.\(numero).titulo"), detalle: L("guia.\(numero).texto"))
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(
                        [L("guia.paso", numero.formatted()), L("guia.\(numero).titulo"), L("guia.\(numero).texto")]
                            .joined(separator: ". ")
                    )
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
