import SwiftUI

/// P8: ficha de dominio. De quién es, qué fuentes lo señalan (con fecha), qué apps lo contactaron,
/// subdominios, webs desde las que se llamó y datos en bruto.
struct FichaDominioVista: View {
    let informe: InformeVista
    let registrable: String
    @Environment(AlmacenInformes.self) private var almacen
    @State private var enBruto = false

    var body: some View {
        Lienzo {
            if let dominio = informe.dominio(registrable) {
                cabecera(dominio)

                Seccion(L("ficha.dominio.seccion.senales")) {
                    if dominio.senales.isEmpty {
                        HStack(alignment: .top, spacing: 12) {
                            GlifoSenal(senal: nil)
                                .accessibilityHidden(true)
                            Text(L("ficha.dominio.sin.senales"))
                                .tipo(.cuerpo)
                                .foregroundStyle(Color.tinta)
                                .accessibilityIdentifier("dominio.senal.ninguna")
                        }
                    } else {
                        ForEach(dominio.senales, id: \.self) { senal in
                            FilaSenal(
                                senal: senal, versionListas: informe.versionListas,
                                soloHosts: soloHosts(senal, dominio)
                            )
                        }
                    }
                }

                Seccion(L("ficha.dominio.seccion.apps")) {
                    apps(dominio)
                }

                if dominio.subdominios.count > 1 {
                    Seccion(L("ficha.dominio.seccion.subdominios")) {
                        ForEach(dominio.subdominios, id: \.self) { nombre in
                            TextoDominio(texto: nombre, enLista: false)
                                .padding(.bottom, 8)
                        }
                    }
                }

                if !dominio.contextos.isEmpty {
                    Seccion(L("ficha.dominio.seccion.webs"), simbolo: "globe") {
                        Text(L("ficha.dominio.webs.texto"))
                            .tipo(.nota)
                            .foregroundStyle(Color.tinta2)
                            .padding(.bottom, 8)
                        ForEach(dominio.contextos, id: \.self) { nombre in
                            TextoDominio(texto: nombre, enLista: false)
                                .padding(.bottom, 8)
                        }
                    }
                }

                if !dominio.bruto.isEmpty {
                    DisclosureGroup(L("ficha.dominio.bruto"), isExpanded: $enBruto) {
                        Pozo {
                            VStack(alignment: .leading, spacing: 6) {
                                ForEach(dominio.bruto, id: \.self) { par in
                                    Text(verbatim: par.clave + ": " + par.valor)
                                        .tipo(.dominioPie)
                                        .foregroundStyle(Color.tinta)
                                        .textSelection(.enabled)
                                }
                            }
                        }
                        .padding(.top, 8)
                    }
                    .font(Tipo.cuerpoFuerte.fuente)
                    .tint(Color.tinta2)
                    .foregroundStyle(Color.tinta)
                    .accessibilityIdentifier("dominio.bruto")
                }
            } else {
                EstadoVacio(
                    titulo: L("ficha.dominio.falta.titulo"), texto: L("ficha.dominio.falta.texto"),
                    id: "dominio.ficha.vacio"
                )
            }
        }
        .navigationTitle(L("ficha.dominio.titulo"))
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("dominio.ficha")
    }

    /// Los hosts que tienen la señal cuando el grupo tiene otros que no la tienen.
    private func soloHosts(_ senal: SenalVista, _ dominio: DominioVista) -> [String] {
        let hosts = dominio.hostsPorSenal[senal] ?? []
        return hosts.count < dominio.subdominios.count ? hosts : []
    }

    private func cabecera(_ dominio: DominioVista) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TextoDominio(texto: dominio.registrable, estilo: .dominioFuerte, enLista: false)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("dominio.ficha.nombre")
            if let ficha = dominio.ficha, !dominio.tieneVariosServicios {
                Text((dominio.quien ?? ficha.empresa) + " · " + ficha.categoria.nombre)
                    .tipo(.cuerpo)
                    .foregroundStyle(Color.tinta2)
                Text(ficha.categoria.explicacion)
                    .tipo(.cuerpo)
                    .foregroundStyle(Color.tinta)
            } else if let ficha = dominio.ficha {
                Text(ficha.empresa)
                    .tipo(.cuerpo)
                    .foregroundStyle(Color.tinta2)
            } else if let quien = dominio.quien {
                Text(L("ficha.dominio.dueno", quien))
                    .tipo(.cuerpo)
                    .foregroundStyle(Color.tinta2)
            } else {
                Text(L("dominio.dueno.desconocido"))
                    .tipo(.cuerpo)
                    .foregroundStyle(Color.tinta2)
            }
            Text(L("ficha.dominio.limite"))
                .tipo(.pie)
                .foregroundStyle(Color.tinta3)
        }
        .padding(.bottom, 32)
    }

    @ViewBuilder
    private func apps(_ dominio: DominioVista) -> some View {
        if dominio.porApp.count == 1, let uso = dominio.porApp.first {
            Text(Ln("ficha.dominio.una.app", uso.veces, almacen.nombre(deId: uso.app)))
                .tipo(.cuerpo)
                .foregroundStyle(Color.tinta)
                .padding(.bottom, 8)
        } else {
            BarrasApps(
                barras: dominio.porApp.map {
                    BarrasApps.Barra(id: $0.app, nombre: almacen.nombre(deId: $0.app), veces: $0.veces)
                },
                esRastreo: dominio.esRastreo
            )
            .padding(.bottom, 8)
        }
        ForEach(dominio.porApp, id: \.self) { uso in
            NavigationLink(value: RutaApp(id: uso.app)) {
                FilaNavegable {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(almacen.nombre(deId: uso.app))
                            .tipo(.cuerpoFuerte)
                            .foregroundStyle(Color.tinta)
                        Text(L("ficha.dominio.primera.ultima", Formato.fechaYHora(uso.primera), Formato.fechaYHora(uso.ultima)))
                            .tipo(.pie)
                            .foregroundStyle(Color.tinta3)
                            .multilineTextAlignment(.leading)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
        }
    }
}
