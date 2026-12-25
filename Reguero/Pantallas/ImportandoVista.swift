import SwiftUI

/// P3: progreso de la lectura con un reguero de siete puntos, o el error que la paró.
struct ImportandoVista: View {
    @Environment(AlmacenInformes.self) private var almacen
    @Environment(\.accessibilityReduceMotion) private var reducirMovimiento
    @Environment(\.accessibilityVoiceOverEnabled) private var vozActiva
    @State private var eligiendo = false
    @State private var enGuia = false

    var body: some View {
        NavigationStack {
            Group {
                switch almacen.importacion {
                case .some(.error(let error)):
                    fallo(error)
                case .some(.leyendo(let leidos, let total)):
                    progreso(leidos: leidos, total: total)
                case .none:
                    Color.fondo
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.fondo)
            .navigationDestination(isPresented: $enGuia) {
                GuiaVista {
                    eligiendo = true
                }
            }
            .importadorDeInformes(mostrar: $eligiendo) { direccion in
                almacen.importar(direccion)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("importando")
    }

    private func fraccion(_ leidos: Int64, _ total: Int64) -> Double {
        total > 0 ? min(1, Double(leidos) / Double(total)) : 0
    }

    private func progreso(leidos: Int64, total: Int64) -> some View {
        let avance = fraccion(leidos, total)
        return VStack(alignment: .leading, spacing: 0) {
            Spacer()
            HStack(alignment: .center, spacing: 8) {
                ForEach(0..<7, id: \.self) { indice in
                    let lleno = avance * 7 >= Double(indice + 1)
                    ZStack {
                        Circle().strokeBorder(Color.linea, lineWidth: 2)
                        Circle().fill(Color.aguaMarca).opacity(lleno ? 1 : 0)
                    }
                    .frame(width: CGFloat(34 - indice * 4), height: CGFloat(34 - indice * 4))
                    .animation(Movimiento.curva(reducido: reducirMovimiento), value: lleno)
                }
            }
            .accessibilityHidden(true)
            if reducirMovimiento || vozActiva {
                ProgressView(value: avance)
                    .tint(Color.aguaMarca)
                    .padding(.top, 16)
            }
            Text(L("importando.titulo"))
                .tipo(.titular)
                .foregroundStyle(Color.tinta)
                .padding(.top, 24)
            if total > 0 {
                Text(L("importando.progreso", Formato.bytes(leidos), Formato.bytes(total)))
                    .tipo(.nota)
                    .foregroundStyle(Color.tinta2)
                    .monospacedDigit()
                    .padding(.top, 4)
            }
            Spacer()
            BotonSecundario(titulo: L("comun.cancelar"), id: "importando.cancelar") {
                almacen.cancelarImportacion()
            }
        }
        .padding(.horizontal, Medida.margen)
        .padding(.bottom, 16)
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
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 34))
                    .foregroundStyle(Color.oxido)
                    .accessibilityHidden(true)
                    .padding(.top, 64)
                Text(L("error.\(clave(error)).titulo"))
                    .tipo(.titulo2)
                    .foregroundStyle(Color.tinta)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("importando.error.\(clave(error))")
                    .padding(.top, 16)
                Text(L("error.\(clave(error)).texto"))
                    .tipo(.cuerpo)
                    .foregroundStyle(Color.tinta2)
                    .padding(.top, 12)
                BotonPrincipal(titulo: L("importando.otro"), id: "importando.otro") {
                    eligiendo = true
                }
                .padding(.top, 24)
                Enlace(titulo: L("inicio.guia"), id: "importando.guia") {
                    enGuia = true
                }
                .padding(.top, 8)
                BotonSecundario(titulo: L("comun.cerrar"), id: "importando.cerrar") {
                    almacen.descartarError()
                }
                .padding(.top, 16)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Medida.margen)
            .padding(.bottom, 32)
        }
    }
}
