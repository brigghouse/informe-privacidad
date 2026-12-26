import SwiftUI

/// Ficha de dominio: de quién es, quién lo señala y qué apps lo contactaron.
struct FichaDominioVista: View {
    let informe: InformeVista
    let registrable: String
    @Environment(AlmacenInformes.self) private var almacen

    var body: some View {
        Group {
            if let dominio = informe.dominio(registrable) {
                lista(dominio)
            } else {
                ContentUnavailableView(
                    L("ficha.dominio.falta.titulo"), systemImage: "globe", description: Text(L("ficha.app.falta.texto"))
                )
            }
        }
        .navigationTitle(L("ficha.dominio.titulo"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func lista(_ dominio: DominioVista) -> some View {
        List {
            identidad(dominio)
            senales(dominio)
            apps(dominio)
            if dominio.subdominios.count > 1 {
                Section(L("ficha.dominio.seccion.subdominios")) {
                    ForEach(dominio.subdominios, id: \.self) { Text(verbatim: $0).textSelection(.enabled) }
                }
            }
            if !dominio.contextos.isEmpty {
                Section {
                    ForEach(dominio.contextos, id: \.self) { Text(verbatim: $0).textSelection(.enabled) }
                } header: {
                    Text(L("ficha.dominio.seccion.webs"))
                } footer: {
                    Text(L("ficha.dominio.webs.texto"))
                }
            }
            if !dominio.bruto.isEmpty {
                Section {
                    DisclosureGroup(L("ficha.dominio.bruto")) {
                        ForEach(dominio.bruto, id: \.self) { par in
                            LabeledContent(par.clave, value: par.valor)
                                .font(.footnote.monospaced())
                                .textSelection(.enabled)
                        }
                    }
                }
            }
        }
    }

    private func identidad(_ dominio: DominioVista) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: dominio.registrable)
                    .font(.title2.bold())
                    .textSelection(.enabled)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("dominio.ficha.nombre")
                if let ficha = dominio.ficha, !dominio.tieneVariosServicios {
                    Text(ficha.categoria.explicacion)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
            if let ficha = dominio.ficha {
                LabeledContent(L("ficha.dominio.empresa"), value: ficha.empresa)
                if !dominio.tieneVariosServicios {
                    if !ficha.servicio.isEmpty && ficha.servicio != ficha.empresa {
                        LabeledContent(L("ficha.dominio.servicio"), value: ficha.servicio)
                    }
                    LabeledContent(L("ficha.dominio.tipo"), value: ficha.categoria.nombre.capitalizadaLaPrimera)
                }
            } else {
                LabeledContent(
                    L("ficha.dominio.empresa"),
                    value: dominio.dueno.isEmpty ? L("ficha.dominio.desconocida") : L("ficha.dominio.dueno", dominio.dueno)
                )
            }
        } footer: {
            Text(L("ficha.dominio.limite"))
        }
    }

    private func senales(_ dominio: DominioVista) -> some View {
        Section(L("ficha.dominio.seccion.senales")) {
            if dominio.senales.isEmpty {
                FilaTexto(titulo: L("senal.ninguna"), detalle: L("ficha.dominio.sin.senales"))
                    .accessibilityIdentifier("dominio.senal.ninguna")
            }
            ForEach(dominio.senales, id: \.self) { senal in
                FilaSenal(senal: senal, versionListas: informe.versionListas, soloHosts: soloHosts(senal, dominio))
            }
        }
        .headerProminence(.increased)
    }

    /// Los hosts que tienen la señal cuando el grupo tiene otros que no la tienen.
    private func soloHosts(_ senal: SenalVista, _ dominio: DominioVista) -> [String] {
        let hosts = dominio.hostsPorSenal[senal] ?? []
        return hosts.count < dominio.subdominios.count ? hosts : []
    }

    private func apps(_ dominio: DominioVista) -> some View {
        Section {
            ForEach(dominio.porApp, id: \.self) { uso in
                NavigationLink(value: RutaApp(id: uso.app)) {
                    HStack(spacing: 12) {
                        InicialApp(nombre: almacen.nombre(deId: uso.app))
                        LabeledContent {
                            Text(uso.veces.formatted()).monospacedDigit()
                        } label: {
                            Text(almacen.nombre(deId: uso.app))
                            Text(L("sensor.ultima", Formato.diaYHora(uso.ultima)))
                        }
                    }
                }
            }
        } header: {
            Text(L("pestana.apps"))
        } footer: {
            Text(L("ficha.dominio.veces"))
        }
        .headerProminence(.increased)
    }
}

/// Una señal con su fuente y la fecha de la lista.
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
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(senal.nombre)
                Text(fuente)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("dominio.senal.fuente")
                if !soloHosts.isEmpty {
                    Text(
                        L("senal.solo.hosts", Formato.lista(Array(soloHosts.prefix(3))))
                            + (soloHosts.count > 3 ? " +\(soloHosts.count - 3)" : "")
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
            }
        } icon: {
            Image(systemName: senal.simbolo)
                .foregroundStyle(senal.cuentaComoRastreo ? AnyShapeStyle(Color.tinte) : AnyShapeStyle(.secondary))
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("dominio.senal.fuente")
    }
}
