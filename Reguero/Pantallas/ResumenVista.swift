import SwiftUI

/// Pantalla principal: accesos a sensores por día, dominios de rastreo y lo que más llama la atención.
struct ResumenVista: View {
    private struct UsoSensor: Identifiable {
        let categoria: CategoriaVista
        let veces: Int
        var id: String { categoria.clave }
    }

    let informe: InformeVista
    @Environment(AlmacenInformes.self) private var almacen
    @Environment(Navegacion.self) private var navegacion
    @Environment(\.dynamicTypeSize) private var tamanoTipo
    @State private var enInformes = false
    @State private var enAjustes = false
    @State private var enExportar = false
    @State private var eligiendo = false

    private var masRastreo: [AppVista] {
        informe.apps
            .filter { $0.dominiosRastreo > 0 }
            .sorted {
                $0.dominiosRastreo != $1.dominiosRastreo
                    ? $0.dominiosRastreo > $1.dominiosRastreo : $0.accesos > $1.accesos
            }
    }

    /// Sensores usados, de más a menos accesos.
    private var sensores: [UsoSensor] {
        var cuenta: [CategoriaVista: Int] = [:]
        for sesion in informe.sesiones { cuenta[sesion.categoria, default: 0] += 1 }
        return cuenta
            .sorted { ($0.value, $1.key.clave) > ($1.value, $0.key.clave) }
            .map { UsoSensor(categoria: $0.key, veces: $0.value) }
    }

    var body: some View {
        List {
            avisos
            seccionSensores
            seccionRastreo
            if !informe.hallazgos.isEmpty {
                Section {
                    ForEach(informe.hallazgos) { hallazgo in
                        FilaHallazgo(hallazgo: hallazgo, informe: informe)
                    }
                } header: {
                    Text(L("resumen.seccion.hallazgos"))
                        .accessibilityIdentifier("resumen.hallazgos")
                }
                .headerProminence(.increased)
            }
            Section {
                NavigationLink(L("ajustes.quenodice")) {
                    TextoLargoVista(titulo: L("ajustes.quenodice"), parrafos: Textos.queNoDice)
                }
                .accessibilityIdentifier("resumen.quenodice")
            }
        }
        .navigationTitle(L("pestana.resumen"))
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(L("informes.titulo"), systemImage: "tray.full") { enInformes = true }
                    .botonDeBarra()
                    .accessibilityIdentifier("resumen.informes")
                Menu {
                    Button(L("exportar.titulo"), systemImage: "square.and.arrow.up") { enExportar = true }
                        .accessibilityIdentifier("resumen.exportar")
                    Button(L("ajustes.titulo"), systemImage: "gearshape") { enAjustes = true }
                        .accessibilityIdentifier("resumen.ajustes")
                } label: {
                    Label(L("comun.mas"), systemImage: "ellipsis")
                }
                .botonDeBarra()
                .accessibilityIdentifier("resumen.mas")
            }
        }
        .sheet(isPresented: $enInformes) {
            InformesVista().environment(almacen)
        }
        .sheet(isPresented: $enAjustes) {
            AjustesVista().environment(almacen)
        }
        .sheet(isPresented: $enExportar) {
            ExportarVista()
                .environment(almacen)
                .presentationDetents([.medium, .large])
                // El cristal dejaba ver el gráfico detrás de las filas.
                .presentationBackground(Color(.systemGroupedBackground))
        }
        .onChange(of: almacen.importacionesIniciadas) {
            enInformes = false
            enAjustes = false
            enExportar = false
        }
        .importadorDeInformes(mostrar: $eligiendo) { direccion in
            almacen.importar(direccion)
        }
    }

    @ViewBuilder
    private var avisos: some View {
        if informe.esEjemplo {
            Section {
                let disposicion = tamanoTipo.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
                disposicion {
                    FilaTexto(titulo: L("ejemplo.titulo"), detalle: L("ejemplo.texto"))
                        .accessibilityIdentifier("banda.ejemplo")
                    Button(L("ejemplo.importar")) { eligiendo = true }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                        .fixedSize()
                        .accessibilityLabel(L("inicio.importar"))
                        .accessibilityIdentifier("resumen.importar")
                }
            }
        }
        if let lineas = almacen.avisoLineas {
            Section {
                Label(Ln("resumen.aviso.lineas", lineas), systemImage: "info.circle")
                    .font(.subheadline)
                    .accessibilityIdentifier("resumen.aviso")
                Button(L("comun.entendido")) { almacen.avisoLineas = nil }
            }
        }
    }

    private var seccionSensores: some View {
        Section {
            if informe.sesiones.isEmpty {
                Text(L("sensores.vacio"))
                    .foregroundStyle(.secondary)
            } else {
                GraficoDias(
                    titulo: L("resumen.accesos"), informe: informe, sesiones: informe.sesiones, id: "resumen.grafico"
                )
                ForEach(sensores) { sensor in
                    NavigationLink(value: RutaSensor(categoria: sensor.categoria)) {
                        LabeledContent {
                            Text(sensor.veces.formatted()).monospacedDigit()
                        } label: {
                            FilaSimbolo(simbolo: sensor.categoria.simbolo) { Text(sensor.categoria.nombre) }
                        }
                    }
                    .accessibilityIdentifier("resumen.sensor." + sensor.categoria.clave)
                }
            }
        }
    }

    private var seccionRastreo: some View {
        let apps = masRastreo
        let maximo = informe.apps.map(\.dominios.count).max() ?? 1
        return Section {
            VStack(alignment: .leading, spacing: 8) {
                Text(Ln("resumen.rastreo", informe.dominios.count, informe.totalRastreo.formatted()))
                    .font(.title3.weight(.semibold))
                Text(L("resumen.rastreo.texto"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                BarraDominios(
                    total: informe.dominios.count, rastreo: informe.totalRastreo,
                    maximo: informe.dominios.count, alto: 12
                )
                .padding(.top, 4)
            }
            .padding(.vertical, 8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                Ln("resumen.rastreo", informe.dominios.count, informe.totalRastreo.formatted())
                    + ". " + L("resumen.rastreo.texto")
            )
            .accessibilityValue(informe.totalRastreo.formatted())
            .accessibilityIdentifier("resumen.rastreo")
            ForEach(apps.prefix(3)) { app in
                FilaApp(app: app, maximo: maximo)
            }
            Button(Ln("resumen.apps.todas", informe.apps.count)) { navegacion.pestana = .apps }
                .accessibilityValue(informe.apps.count.formatted())
                .accessibilityIdentifier("resumen.apps.todas")
            Button(Ln("resumen.dominios.todos", informe.dominios.count)) { navegacion.pestana = .dominios }
                .accessibilityIdentifier("resumen.dominios.todos")
        } header: {
            Text(L("resumen.seccion.rastreo"))
        }
        .headerProminence(.increased)
    }
}

/// Un hallazgo: el hecho y, debajo, por qué puede ser normal.
struct FilaHallazgo: View {
    let hallazgo: HallazgoVista
    let informe: InformeVista
    @Environment(AlmacenInformes.self) private var almacen

    private var nombreApp: String {
        hallazgo.app.map { almacen.nombre(deId: $0) } ?? ""
    }

    private var sensor: String { hallazgo.categoria?.nombreEnFrase ?? L("hallazgo.un.sensor") }

    private var hecho: String {
        let valor = Int(hallazgo.valor)
        switch hallazgo.regla {
        case .masRastreo: return Ln("hallazgo.masRastreo", valor, nombreApp)
        case .madrugada: return L("hallazgo.madrugada", nombreApp, sensor)
        case .muchaUbicacion: return Ln("hallazgo.muchaUbicacion", valor, nombreApp)
        case .sesionLarga: return L("hallazgo.sesionLarga", nombreApp, sensor, Formato.duracion(hallazgo.valor))
        case .dominioComun: return Ln("hallazgo.dominioComun", valor, hallazgo.dominio ?? "")
        case .sinRastreo: return Ln("hallazgo.sinRastreo", valor)
        }
    }

    private var simbolo: String {
        switch hallazgo.regla {
        case .masRastreo: return "flag.fill"
        case .madrugada: return "moon.fill"
        case .muchaUbicacion, .sesionLarga: return hallazgo.categoria?.simbolo ?? "clock.fill"
        case .dominioComun: return "square.stack.3d.up.fill"
        case .sinRastreo: return "minus.circle.fill"
        }
    }

    var body: some View {
        if let app = hallazgo.app, informe.app(app) != nil {
            NavigationLink(value: RutaApp(id: app)) { contenido }
        } else if let dominio = hallazgo.dominio, informe.dominio(dominio) != nil {
            NavigationLink(value: RutaDominio(registrable: dominio)) { contenido }
        } else {
            contenido
        }
    }

    private var contenido: some View {
        FilaSimbolo(simbolo: simbolo) {
            VStack(alignment: .leading, spacing: 2) {
                Text(hecho)
                Text(L("hallazgo." + hallazgo.regla.rawValue + ".matiz"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
