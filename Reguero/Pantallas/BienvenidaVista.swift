import SwiftUI

/// P0: tres páginas que dicen qué es el informe, qué hace Reguero y qué no hace.
struct BienvenidaVista: View {
    let alTerminar: () -> Void
    @State private var pagina = 0
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento

    private let paginas = 3

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Enlace(titulo: L("bienvenida.saltar"), id: "bienvenida.saltar", accion: alTerminar)
            }
            .padding(.horizontal, Medida.margen)

            TabView(selection: $pagina) {
                ForEach(0..<paginas, id: \.self) { indice in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            RegueroBienvenida(pagina: indice)
                                .frame(height: 220)
                            Text(L("bienvenida.\(indice + 1).titulo"))
                                .tipo(.titulo)
                                .foregroundStyle(Color.tinta)
                                .accessibilityAddTraits(.isHeader)
                                .padding(.top, 24)
                            Text(L("bienvenida.\(indice + 1).texto"))
                                .tipo(.cuerpo)
                                .foregroundStyle(Color.tinta2)
                                .padding(.top, 12)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Medida.margen)
                    }
                    .tag(indice)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            VStack(spacing: 16) {
                HStack(spacing: 8) {
                    ForEach(0..<paginas, id: \.self) { indice in
                        Circle()
                            .fill(indice == pagina ? Color.tinte : Color.linea)
                            .frame(width: 8, height: 8)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(L("bienvenida.pagina", (pagina + 1).formatted(), paginas.formatted()))

                if pagina < paginas - 1 {
                    BotonPrincipal(titulo: L("bienvenida.siguiente"), id: "bienvenida.siguiente") {
                        withAnimation(Movimiento.curva(reducido: reducirMovimiento)) {
                            pagina += 1
                        }
                    }
                } else {
                    BotonPrincipal(titulo: L("bienvenida.empezar"), id: "bienvenida.empezar", accion: alTerminar)
                }
            }
            .padding(.horizontal, Medida.margen)
            .padding(.bottom, 16)
        }
        .background(Color.fondo)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("bienvenida")
    }
}
