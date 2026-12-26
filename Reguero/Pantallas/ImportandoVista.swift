import SwiftUI

/// Progreso de la lectura, o el error que la paró.
struct ImportandoVista: View {
    @Environment(AlmacenInformes.self) private var almacen
    @State private var eligiendo = false
    @State private var enGuia = false

    var body: some View {
        NavigationStack {
            Group {
                switch almacen.importacion {
                case .some(.error(let error)): fallo(error)
                case .some(.leyendo(let leidos, let total)): progreso(leidos: leidos, total: total)
                case .none: Color.clear
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .navigationDestination(isPresented: $enGuia) {
                GuiaVista { eligiendo = true }
            }
            .importadorDeInformes(mostrar: $eligiendo) { direccion in
                almacen.importar(direccion)
            }
        }
    }

    private func progreso(leidos: Int64, total: Int64) -> some View {
        VStack(spacing: 12) {
            Text(L("importando.titulo"))
                .font(.headline)
            ProgressView(value: total > 0 ? min(1, Double(leidos) / Double(total)) : 0)
                .frame(maxWidth: 240)
            Text(total > 0 ? L("importando.progreso", Formato.bytes(leidos), Formato.bytes(total)) : " ")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Button(L("comun.cancelar")) { almacen.cancelarImportacion() }
                .frame(minHeight: 44)
                .accessibilityIdentifier("importando.cancelar")
        }
        .padding(32)
    }

    private func clave(_ error: ErrorImportacion) -> String {
        switch error {
        case .noEsInforme: return "noesinforme"
        case .vacio: return "vacio"
        case .demasiadoGrande: return "grande"
        case .sinPermiso: return "permiso"
        case .interno: return "interno"
        }
    }

    private func fallo(_ error: ErrorImportacion) -> some View {
        ContentUnavailableView {
            Label(L("error.\(clave(error)).titulo"), systemImage: "exclamationmark.triangle")
                .accessibilityIdentifier("importando.error.\(clave(error))")
        } description: {
            Text(L("error.\(clave(error)).texto"))
        } actions: {
            Button { eligiendo = true } label: { RotuloBoton(L("importando.otro"), sobreTinte: true) }
                .botonPrincipal()
                .accessibilityIdentifier("importando.otro")
            Button(L("inicio.guia")) { enGuia = true }
                .frame(minHeight: 44)
                .accessibilityIdentifier("importando.guia")
        }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L("comun.cerrar"), systemImage: "xmark") { almacen.descartarError() }
                    .botonDeBarra()
                    .accessibilityIdentifier("importando.cerrar")
            }
        }
    }
}
