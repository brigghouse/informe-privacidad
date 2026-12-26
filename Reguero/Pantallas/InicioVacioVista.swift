import SwiftUI

/// Sin informes: qué hace la app y las dos formas de empezar.
struct InicioVacioVista: View {
    @Environment(AlmacenInformes.self) private var almacen
    @State private var eligiendo = false
    @ScaledMetric(relativeTo: .title) private var anchoSimbolo = 40.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                Text(L("inicio.vacio.titulo"))
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("inicio.vacio.titulo")
                VStack(alignment: .leading, spacing: 24) {
                    ventaja("camera.fill", 1)
                    ventaja("network", 2)
                    ventaja("lock.iphone", 3)
                }
                NavigationLink {
                    GuiaVista { eligiendo = true }
                } label: {
                    HStack {
                        Text(L("inicio.guia"))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    .padding(16)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("inicio.guia")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, 32)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Button { eligiendo = true } label: { RotuloBoton(L("inicio.importar"), sobreTinte: true) }
                    .botonPrincipal()
                    .accessibilityIdentifier("inicio.importar")
                Button { almacen.cargarEjemplo() } label: { RotuloBoton(L("inicio.ejemplo")) }
                    .botonSecundario()
                    .accessibilityIdentifier("inicio.ejemplo")
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color(.systemGroupedBackground))
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
        .importadorDeInformes(mostrar: $eligiendo) { direccion in
            almacen.importar(direccion)
        }
    }

    private func ventaja(_ simbolo: String, _ numero: Int) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: simbolo)
                .font(.title)
                .foregroundStyle(Color.tinte)
                .frame(width: anchoSimbolo)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(L("inicio.\(numero).titulo")).font(.headline)
                Text(L("inicio.\(numero).texto")).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
