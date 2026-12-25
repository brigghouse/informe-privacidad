import SwiftUI

/// P2: cómo activar el informe en Ajustes, esperar, exportarlo y abrirlo en Reguero.
/// No cita rótulos literales de iOS que no se han podido comprobar (pendiente T15b).
struct GuiaVista: View {
    let alImportar: () -> Void

    var body: some View {
        Lienzo {
            Text(L("guia.entrada"))
                .tipo(.cuerpo)
                .foregroundStyle(Color.tinta2)
                .padding(.bottom, 24)
            paso(1, .activar)
            Aviso(tipo: .informativo, texto: L("guia.aviso.desactivar"))
                .padding(.bottom, 32)
            paso(2, .esperar)
            paso(3, .exportar)
            paso(4, .abrir)
            BotonPrincipal(titulo: L("inicio.importar"), id: "guia.importar", accion: alImportar)
        }
        .navigationTitle(L("guia.titulo"))
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("guia")
    }

    private func paso(_ numero: Int, _ dibujo: DibujoGuia.Paso) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(numero.formatted())
                    .font(Tipo.cifra.fuente)
                    .foregroundStyle(Color.tinte)
                    .frame(minWidth: 44, alignment: .leading)
                    .accessibilityLabel(L("guia.paso", numero.formatted()))
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("guia.\(numero).titulo"))
                        .tipo(.titular)
                        .foregroundStyle(Color.tinta)
                        .accessibilityAddTraits(.isHeader)
                    Text(L("guia.\(numero).texto"))
                        .tipo(.cuerpo)
                        .foregroundStyle(Color.tinta)
                }
            }
            Pozo {
                DibujoGuia(paso: dibujo)
            }
        }
        .padding(.bottom, 24)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("guia.paso.\(numero)")
    }
}
