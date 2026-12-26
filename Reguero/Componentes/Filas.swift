import SwiftUI

extension EnvironmentValues {
    /// Cuántas pantallas hay debajo de esta. Una lista pinta como elegida la fila cuyo destino ya
    /// está en la pila, y de una app se va a un dominio y de ahí a la misma app: con el nivel en la
    /// ruta, cada visita es distinta.
    @Entry var nivel = 0
}

struct RutaApp: Hashable {
    let id: String
    var nivel = 0
}

struct RutaDominio: Hashable {
    let registrable: String
    var nivel = 0
}

/// Un sensor en todo el informe.
struct RutaSensor: Hashable {
    let categoria: CategoriaVista
}

/// Las sesiones de una app con un sensor.
struct RutaSesiones: Hashable {
    let app: String
    let categoria: CategoriaVista
    /// Desde la ficha de la app no hace falta volver a enlazarla.
    var desdeLaApp = false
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

/// Fila de app: nombre, sensores que usó, cuántos de sus dominios tienen señales y la barra.
struct FilaApp: View {
    let app: AppVista
    let maximo: Int
    @Environment(AlmacenInformes.self) private var almacen
    @Environment(\.dynamicTypeSize) private var tamanoTipo
    @Environment(\.nivel) private var nivel

    private var nombre: String { almacen.nombre(de: app) }

    private var cuenta: String {
        app.dominios.isEmpty
            ? L("app.cuenta.sinred") : L("app.cuenta", app.dominiosRastreo.formatted(), app.dominios.count.formatted())
    }

    private var fraseAccesible: String {
        var partes = [nombre, app.fraseDominios]
        let categorias = app.categorias
        if !categorias.isEmpty {
            partes.append(L("app.accesible.sensores", Formato.lista(categorias.map(\.nombreEnFrase))))
        }
        return partes.joined(separator: ". ")
    }

    var body: some View {
        NavigationLink(value: RutaApp(id: app.id, nivel: nivel)) {
            HStack(spacing: 12) {
                if !tamanoTipo.isAccessibilitySize {
                    InicialApp(nombre: nombre)
                }
                VStack(alignment: .leading, spacing: 8) {
                    if tamanoTipo.isAccessibilitySize {
                        Text(nombre)
                        Text(cuenta).foregroundStyle(.secondary)
                    } else {
                        HStack(spacing: 8) {
                            Text(nombre).lineLimit(1)
                            sensores
                            Spacer(minLength: 8)
                            Text(cuenta)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .fixedSize()
                        }
                    }
                    BarraDominios(total: app.dominios.count, rastreo: app.dominiosRastreo, maximo: maximo)
                }
            }
            .padding(.vertical, 4)
        }
        .accessibilityLabel(fraseAccesible)
        .accessibilityIdentifier("app.fila." + app.id)
    }

    private var sensores: some View {
        HStack(spacing: 4) {
            ForEach(app.categorias.prefix(3), id: \.self) { categoria in
                Image(systemName: categoria.simbolo)
            }
        }
        .font(.caption)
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
    @Environment(\.dynamicTypeSize) private var tamanoTipo
    @Environment(\.nivel) private var nivel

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
        NavigationLink(value: RutaDominio(registrable: dominio.registrable, nivel: nivel)) {
            FilaSimbolo(simbolo: esRastreo ? "flag.fill" : "globe", tenido: esRastreo) {
                // No es un `LabeledContent`: en cuanto el servicio ocupa dos líneas, baja la cifra.
                let grande = tamanoTipo.isAccessibilitySize
                let disposicion = grande
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 12))
                disposicion {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: dominio.registrable)
                            .lineLimit(grande ? 3 : 2)
                            .truncationMode(.middle)
                        Text(quien)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(grande ? nil : 1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(veces.formatted())
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityLabel(Text(verbatim: dominio.registrable))
        .accessibilityValue([quien, SenalVista.frase(senales), Ln("veces", veces)].joined(separator: ". "))
        .accessibilityIdentifier("dominio.fila." + dominio.registrable)
    }
}
