import SwiftUI

/// Glifos de señal propios (sección 8.2). El color nunca va solo: cada señal tiene su forma.
/// `senal == nil` dibuja la raya de «sin señales conocidas».
struct GlifoSenal: View {
    let senal: SenalVista?
    var tamano: CGFloat = 20

    private var k: CGFloat { tamano / 20 }

    private var color: Color {
        guard let senal else { return .tinta3 }
        return senal.cuentaComoRastreo ? .tinteMarca : .aguaMarca
    }

    var body: some View {
        ZStack {
            switch senal {
            case .some(.apple):
                Circle()
                    .strokeBorder(color, lineWidth: 2.5 * k)
                    .frame(width: 18 * k, height: 18 * k)
                Circle()
                    .fill(color)
                    .frame(width: 8 * k, height: 8 * k)
            case .some(.listaRastreo):
                Circle()
                    .fill(color)
                    .frame(width: 18 * k, height: 18 * k)
            case .some(.listaPublicidad):
                RoundedRectangle(cornerRadius: 2 * k, style: .continuous)
                    .fill(color)
                    .frame(width: 13 * k, height: 13 * k)
                    .rotationEffect(.degrees(45))
            case .some(.catalogo):
                Circle()
                    .fill(color)
                    .frame(width: 18 * k, height: 18 * k)
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: 9 * k)
                    }
                Circle()
                    .strokeBorder(color, lineWidth: 2.5 * k)
                    .frame(width: 18 * k, height: 18 * k)
            case .none:
                Capsule()
                    .fill(color)
                    .frame(width: 14 * k, height: 2.5 * k)
            }
        }
        .frame(width: tamano, height: tamano)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(senal?.nombre ?? L("senal.ninguna"))
    }
}

/// Hilera de glifos de 14 pt para las filas de lista.
struct GlifosSenales: View {
    private let senales: [SenalVista]

    init(senales: [SenalVista]) {
        // Varios servicios del catálogo se dibujan una vez, salvo que unos cuenten como rastreo y
        // otros no: el glifo cambia de color.
        var vistos = Set<String>()
        self.senales = senales.filter { vistos.insert($0.clave + String($0.cuentaComoRastreo)).inserted }
    }

    static func frase(_ senales: [SenalVista]) -> String {
        var nombres: [String] = []
        for senal in senales where !nombres.contains(senal.nombre) { nombres.append(senal.nombre) }
        return nombres.isEmpty ? L("senal.ninguna") : Formato.lista(nombres)
    }

    var body: some View {
        HStack(spacing: 4) {
            if senales.isEmpty {
                GlifoSenal(senal: nil, tamano: 14)
            } else {
                ForEach(senales, id: \.self) { senal in
                    GlifoSenal(senal: senal, tamano: 14)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(GlifosSenales.frase(senales))
    }
}

/// Señal con su fuente y la fecha de la lista: la procedencia va siempre a la vista.
struct FilaSenal: View {
    let senal: SenalVista
    let versionListas: String
    /// Hosts que tienen esta señal, si no son todos los del grupo.
    var soloHosts: [String] = []

    private var fuente: String {
        switch senal {
        case .apple: return L("senal.apple.fuente")
        case .listaRastreo: return L("senal.rastreo.fuente", versionListas)
        case .listaPublicidad: return L("senal.publicidad.fuente", versionListas)
        case .catalogo(_, let servicio, let categoria):
            return L("senal.catalogo.fuente", servicio.isEmpty ? categoria.nombre : servicio + ", " + categoria.nombre)
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            GlifoSenal(senal: senal)
                .padding(.top, 2)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(senal.nombre)
                    .tipo(.cuerpo)
                    .foregroundStyle(Color.tinta)
                Text(fuente)
                    .tipo(.pie)
                    .foregroundStyle(Color.tinta3)
                    .accessibilityIdentifier("dominio.senal.fuente")
                if !soloHosts.isEmpty {
                    Text(
                        L("senal.solo.hosts", Formato.lista(Array(soloHosts.prefix(3))))
                            + (soloHosts.count > 3 ? " +\(soloHosts.count - 3)" : "")
                    )
                    .tipo(.pie)
                    .foregroundStyle(Color.tinta2)
                }
            }
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
