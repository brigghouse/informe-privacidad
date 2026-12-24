import Nucleo
import SwiftUI

/// P1 del plan, todavía sin acciones: el esqueleto solo demuestra que la app arranca,
/// que enlaza con el paquete Nucleo y que los textos salen en español y en inglés.
/// El aspecto definitivo lo fija `DISENO.md`; los botones llegan con la tarea T9.
struct InicioVacioVista: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("inicio.vacio.titulo")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("inicio.vacio.titulo")
            Text("inicio.vacio.texto")
                .font(.body)
                .foregroundStyle(.secondary)
            Text("inicio.vacio.formato \(Nucleo.extensionInforme)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(24)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("inicio.vacio")
    }
}

#Preview {
    InicioVacioVista()
}
