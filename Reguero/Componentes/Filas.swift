import SwiftUI

/// Rutas de navegación compartidas por las cuatro pestañas.
struct RutaApp: Hashable {
    let id: String
}

struct RutaDominio: Hashable {
    let registrable: String
}

/// Fila de app (P4 y P5): nombre e insignia, identificador, reguero y sensores usados.
/// Para VoiceOver es un solo elemento con la frase completa.
struct FilaApp: View {
    let app: AppVista
    let vecesMaximas: Int
    @Environment(AlmacenInformes.self) private var almacen
    @Environment(\.dynamicTypeSize) private var tamanoTipo

    private var nombre: String { almacen.nombre(de: app) }

    private var fraseAccesible: String {
        var partes = [nombre]
        if app.dominios.isEmpty {
            partes.append(L("app.accesible.sinred"))
        } else {
            partes.append(L("app.accesible.rastreo", app.dominiosRastreo.formatted(), app.dominios.count.formatted()))
        }
        let categorias = app.categorias
        if !categorias.isEmpty {
            partes.append(L("app.accesible.sensores", Formato.lista(categorias.map(\.nombreEnFrase))))
        }
        return partes.joined(separator: ". ")
    }

    var body: some View {
        NavigationLink(value: RutaApp(id: app.id)) {
            FilaNavegable(altoMinimo: 88) {
                VStack(alignment: .leading, spacing: 6) {
                    if tamanoTipo >= .accessibility1 {
                        VStack(alignment: .leading, spacing: 6) {
                            titulo
                            Insignia(rastreo: app.dominiosRastreo)
                        }
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            titulo
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Insignia(rastreo: app.dominiosRastreo)
                        }
                    }
                    TextoDominio(texto: app.id, color: .tinta3)
                    HStack(alignment: .center, spacing: 8) {
                        HileraReguero(puntos: app.reguero, vecesMaximas: vecesMaximas)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        sensores
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(fraseAccesible)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("app.fila." + app.id)
    }

    private var titulo: some View {
        Text(nombre)
            .tipo(.titular)
            .foregroundStyle(Color.tinta)
            .multilineTextAlignment(.leading)
    }

    private var sensores: some View {
        let categorias = app.categorias
        let visibles = Array(categorias.prefix(5))
        return HStack(spacing: 6) {
            ForEach(visibles, id: \.self) { categoria in
                Image(systemName: categoria.simbolo)
                    .font(.system(size: 15))
            }
            if categorias.count > visibles.count {
                Text(verbatim: "+\(categorias.count - visibles.count)")
                    .font(Tipo.pie.fuente)
            }
        }
        .foregroundStyle(Color.tinta2)
        .fixedSize()
    }
}

/// Fila de dominio (P6 y P7): dominio registrable en monoespaciada, de quién es, señales y veces.
struct FilaDominio: View {
    let dominio: DominioVista
    /// Si se pasa, las veces son las de esa app y no el total.
    var soloApp: String?
    /// Señales de los hosts que contactó esa app; si no se pasan, las de todo el grupo.
    var senalesDeLaApp: [SenalVista]?
    @Environment(\.dynamicTypeSize) private var tamanoTipo

    private var veces: Int {
        if let soloApp {
            return dominio.porApp.first { $0.app == soloApp }?.veces ?? 0
        }
        return dominio.veces
    }

    private var cuenta: String {
        if soloApp != nil { return Ln("veces", veces) }
        return Ln("dominio.apps", dominio.porApp.count) + " · " + Ln("veces", veces)
    }

    private var senales: [SenalVista] { senalesDeLaApp ?? dominio.senales }

    private var quien: String { dominio.quien ?? L("dominio.dueno.desconocido") }

    private var fraseAccesible: String {
        return [quien, GlifosSenales.frase(senales), cuenta].joined(separator: ". ")
    }

    var body: some View {
        NavigationLink(value: RutaDominio(registrable: dominio.registrable)) {
            FilaNavegable {
                if tamanoTipo >= .accessibility1 {
                    VStack(alignment: .leading, spacing: 4) {
                        izquierda
                        GlifosSenales(senales: senales)
                        Text(cuenta).tipo(.pie).foregroundStyle(Color.tinta3)
                    }
                } else {
                    HStack(alignment: .center, spacing: 12) {
                        izquierda
                            .frame(maxWidth: .infinity, alignment: .leading)
                        VStack(alignment: .trailing, spacing: 6) {
                            GlifosSenales(senales: senales)
                            Text(cuenta)
                                .tipo(.pie)
                                .foregroundStyle(Color.tinta3)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: dominio.registrable))
        .accessibilityValue(fraseAccesible)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("dominio.fila." + dominio.registrable)
    }

    private var izquierda: some View {
        VStack(alignment: .leading, spacing: 4) {
            TextoDominio(texto: dominio.registrable)
            Text(quien)
                .tipo(.nota)
                .foregroundStyle(Color.tinta2)
        }
    }
}
