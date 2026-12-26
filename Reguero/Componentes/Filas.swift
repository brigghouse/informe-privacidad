import SwiftUI

struct RutaApp: Hashable {
    let id: String
}

struct RutaDominio: Hashable {
    let registrable: String
}

/// Un sensor en todo el informe.
struct RutaSensor: Hashable {
    let categoria: CategoriaVista
}

/// Las sesiones de una app con un sensor.
struct RutaSesiones: Hashable {
    let app: String
    let categoria: CategoriaVista
}

extension AppVista {
    /// «9 de 11 dominios con señales de rastreo».
    var fraseDominios: String {
        if dominios.isEmpty { return L("app.sinred") }
        if dominiosRastreo == 0 { return Ln("app.dominios.sin", dominios.count) }
        return Ln("app.dominios", dominios.count, dominiosRastreo.formatted())
    }
}

extension SenalVista {
    var simbolo: String {
        switch self {
        case .apple: return "flag.fill"
        case .listaRastreo: return "list.bullet"
        case .listaPublicidad: return "megaphone.fill"
        case .catalogo: return "book.closed.fill"
        }
    }

    static func frase(_ senales: [SenalVista]) -> String {
        var nombres: [String] = []
        for senal in senales where !nombres.contains(senal.nombre) { nombres.append(senal.nombre) }
        return nombres.isEmpty ? L("senal.ninguna") : Formato.lista(nombres)
    }
}

/// Inicial de la app. El informe no trae iconos y pedirlos obligaría a usar la red.
struct InicialApp: View {
    let nombre: String
    @ScaledMetric(relativeTo: .body) private var lado = 36.0

    var body: some View {
        Text(verbatim: nombre.first.map { String($0).uppercased() } ?? "?")
            .font(.headline)
            .foregroundStyle(.secondary)
            .frame(width: min(lado, 56), height: min(lado, 56))
            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: min(lado, 56) * 0.225, style: .continuous))
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .accessibilityHidden(true)
    }
}

/// Fila de app: nombre, barra de dominios y sensores que usó.
struct FilaApp: View {
    let app: AppVista
    let maximo: Int
    @Environment(AlmacenInformes.self) private var almacen
    @Environment(\.dynamicTypeSize) private var tamanoTipo

    private var nombre: String { almacen.nombre(de: app) }

    private var fraseAccesible: String {
        var partes = [nombre, app.fraseDominios]
        let categorias = app.categorias
        if !categorias.isEmpty {
            partes.append(L("app.accesible.sensores", Formato.lista(categorias.map(\.nombreEnFrase))))
        }
        return partes.joined(separator: ". ")
    }

    var body: some View {
        NavigationLink(value: RutaApp(id: app.id)) {
            HStack(spacing: 12) {
                if !tamanoTipo.isAccessibilitySize {
                    InicialApp(nombre: nombre)
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(nombre)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if !tamanoTipo.isAccessibilitySize {
                            sensores
                        }
                    }
                    BarraDominios(total: app.dominios.count, rastreo: app.dominiosRastreo, maximo: maximo)
                    Text(app.fraseDominios)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
        .accessibilityLabel(fraseAccesible)
        .accessibilityIdentifier("app.fila." + app.id)
    }

    private var sensores: some View {
        HStack(spacing: 6) {
            ForEach(app.categorias.prefix(4), id: \.self) { categoria in
                Image(systemName: categoria.simbolo)
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .fixedSize()
    }
}

/// Fila de dominio: nombre, de quién es, bandera si tiene señales de rastreo y veces.
struct FilaDominio: View {
    let dominio: DominioVista
    /// Si se pasa, las veces son las de esa app y no el total.
    var soloApp: String?
    /// Señales de los hosts que contactó esa app; si no se pasan, las de todo el grupo.
    var senalesDeLaApp: [SenalVista]?

    private var veces: Int {
        if let soloApp {
            return dominio.porApp.first { $0.app == soloApp }?.veces ?? 0
        }
        return dominio.veces
    }

    private var senales: [SenalVista] { senalesDeLaApp ?? dominio.senales }
    private var esRastreo: Bool { senales.contains { $0.cuentaComoRastreo } }
    private var quien: String { dominio.quien ?? L("dominio.dueno.desconocido") }

    var body: some View {
        NavigationLink(value: RutaDominio(registrable: dominio.registrable)) {
            HStack(spacing: 12) {
                Image(systemName: esRastreo ? "flag.fill" : "globe")
                    .foregroundStyle(esRastreo ? AnyShapeStyle(Color.tinte) : AnyShapeStyle(.secondary))
                    .frame(minWidth: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: dominio.registrable)
                        .lineLimit(2)
                        .truncationMode(.middle)
                    Text(quien)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(veces.formatted())
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityLabel(Text(verbatim: dominio.registrable))
        .accessibilityValue([quien, SenalVista.frase(senales), Ln("veces", veces)].joined(separator: ". "))
        .accessibilityIdentifier("dominio.fila." + dominio.registrable)
    }
}
