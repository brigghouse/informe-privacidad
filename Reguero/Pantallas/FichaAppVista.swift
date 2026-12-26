import SwiftUI

/// Ficha de una app: sensores que usó, dominios con los que habló y qué se puede hacer.
struct FichaAppVista: View {
    let informe: InformeVista
    let idApp: String
    @Environment(AlmacenInformes.self) private var almacen
    @State private var renombrando = false
    @State private var borrador = ""

    var body: some View {
        Group {
            if let app = informe.app(idApp) {
                lista(app)
            } else {
                ContentUnavailableView(
                    L("ficha.app.falta.titulo"), systemImage: "app.dashed", description: Text(L("ficha.app.falta.texto"))
                )
            }
        }
        .navigationTitle(almacen.nombre(deId: idApp))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(L("ficha.app.renombrar"), systemImage: "pencil") {
                    borrador = almacen.nombre(deId: idApp)
                    renombrando = true
                }
                .botonDeBarra()
                .accessibilityIdentifier("app.ficha.renombrar")
            }
        }
        .alert(L("ficha.app.renombrar"), isPresented: $renombrando) {
            TextField(L("ficha.app.renombrar.campo"), text: $borrador)
                .accessibilityIdentifier("app.ficha.alias")
            Button(L("comun.guardar")) { almacen.renombrar(idApp, como: borrador) }
            Button(L("comun.cancelar"), role: .cancel) {}
        } message: {
            Text(L("ficha.app.renombrar.texto"))
        }
    }

    private func lista(_ app: AppVista) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Text(app.fraseDominios)
                        .accessibilityIdentifier("app.ficha.frase")
                    BarraDominios(
                        total: app.dominios.count, rastreo: app.dominiosRastreo, maximo: app.dominios.count, alto: 12
                    )
                }
                .padding(.vertical, 4)
                NavigationLink(L("ficha.app.seccion.hacer")) { QueHacerVista() }
                    .accessibilityIdentifier("app.ficha.hacer")
            } footer: {
                Text(verbatim: app.id).textSelection(.enabled)
            }
            Section(L("ficha.app.seccion.sensores")) {
                if app.sesiones.isEmpty {
                    Text(L("ficha.app.sin.sensores")).foregroundStyle(.secondary)
                }
                ForEach(app.usos, id: \.categoria) { uso in
                    filaSensor(app, uso)
                }
            }
            .headerProminence(.increased)
            if !app.dominios.isEmpty {
                Section(L("pestana.dominios")) {
                    ForEach(app.dominios, id: \.self) { nombre in
                        if let dominio = informe.dominio(nombre) {
                            FilaDominio(dominio: dominio, soloApp: app.id, senalesDeLaApp: app.senales[nombre])
                        }
                    }
                }
                .headerProminence(.increased)
            }
        }
    }

    private func filaSensor(_ app: AppVista, _ uso: UsoSensorVista) -> some View {
        let categoria = uso.categoria
        let ultima = app.sesiones.lazy.filter { $0.categoria == categoria }.map(\.momento).max()
        return NavigationLink(value: RutaSesiones(app: app.id, categoria: categoria, desdeLaApp: true)) {
            FilaSimbolo(simbolo: categoria.simbolo) {
                LabeledContent {
                    Text(uso.veces.formatted()).monospacedDigit()
                } label: {
                    Text(categoria.nombre)
                    if let ultima {
                        Text(L("sensor.ultima", Formato.diaYHora(ultima)))
                    }
                }
            }
        }
        .accessibilityIdentifier("app.ficha.sensor." + categoria.clave)
    }
}

/// Lo que se puede hacer desde Ajustes. Reguero no cambia nada.
struct QueHacerVista: View {
    var body: some View {
        List {
            Section {
                ForEach(1...3, id: \.self) { numero in
                    FilaTexto(titulo: L("hacer.\(numero).titulo"), detalle: L("hacer.\(numero).texto"))
                }
            } footer: {
                Text(L("hacer.pie"))
            }
        }
        .navigationTitle(L("ficha.app.seccion.hacer"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
