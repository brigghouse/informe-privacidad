import SwiftUI

/// P1: inicio sin informes. Importar, explorar el ejemplo o leer cómo se consigue el informe.
struct InicioVacioVista: View {
    @Environment(AlmacenInformes.self) private var almacen
    @State private var eligiendo = false
    @State private var enGuia = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                RegueroQuieto(color: .tinteMarca, escala: 1.15)
                    .padding(.top, 48)
                Text(L("inicio.vacio.titulo"))
                    .tipo(.titulo)
                    .foregroundStyle(Color.tinta)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("inicio.vacio.titulo")
                    .padding(.top, 24)
                Text(L("inicio.vacio.texto"))
                    .tipo(.cuerpo)
                    .foregroundStyle(Color.tinta2)
                    .padding(.top, 12)
                BotonPrincipal(titulo: L("inicio.importar"), id: "inicio.importar") {
                    eligiendo = true
                }
                .padding(.top, 24)
                BotonSecundario(titulo: L("inicio.ejemplo"), id: "inicio.ejemplo") {
                    almacen.cargarEjemplo()
                }
                .padding(.top, 12)
                Enlace(titulo: L("inicio.guia"), id: "inicio.guia") {
                    enGuia = true
                }
                .padding(.top, 16)
                Text(L("inicio.pie"))
                    .tipo(.pie)
                    .foregroundStyle(Color.tinta3)
                    .padding(.top, 32)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Medida.margen)
            .padding(.bottom, 32)
        }
        .background(Color.fondo)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("inicio.vacio")
        .navigationDestination(isPresented: $enGuia) {
            GuiaVista {
                eligiendo = true
            }
        }
        .importadorDeInformes(mostrar: $eligiendo) { direccion in
            almacen.importar(direccion)
        }
    }
}
