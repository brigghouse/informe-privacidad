import SwiftUI

/// Un sensor en todo el informe: accesos por día y apps que lo usaron.
struct SensorVista: View {
    struct UsoApp: Identifiable {
        let id: String
        let veces: Int
        let tiempo: TimeInterval
    }

    let informe: InformeVista
    let categoria: CategoriaVista
    @Environment(AlmacenInformes.self) private var almacen
    private let sesiones: [SesionVista]
    private let usos: [UsoApp]

    init(informe: InformeVista, categoria: CategoriaVista) {
        self.informe = informe
        self.categoria = categoria
        let suyas = informe.sesiones.filter { $0.categoria == categoria }
        self.sesiones = suyas
        self.usos = Dictionary(grouping: suyas, by: \.app)
            .map { app, lista in
                UsoApp(id: app, veces: lista.count, tiempo: lista.compactMap(\.duracion).reduce(0, +))
            }
            .sorted { ($0.veces, $0.tiempo, $1.id) > ($1.veces, $1.tiempo, $0.id) }
    }

    var body: some View {
        List {
            Section {
                GraficoDias(
                    titulo: L("resumen.cifra.accesos"), informe: informe, sesiones: sesiones,
                    id: "sensores.dia." + categoria.clave
                )
            }
            Section(L("pestana.apps")) {
                ForEach(usos) { uso in
                    NavigationLink(value: RutaSesiones(app: uso.id, categoria: categoria)) {
                        HStack(spacing: 12) {
                            InicialApp(nombre: almacen.nombre(deId: uso.id))
                            LabeledContent {
                                Text(uso.veces.formatted()).monospacedDigit()
                            } label: {
                                Text(almacen.nombre(deId: uso.id))
                                if uso.tiempo > 0 {
                                    Text(L("sensor.tiempo", Formato.duracion(uso.tiempo)))
                                }
                            }
                        }
                    }
                    .accessibilityIdentifier("sensor.app." + uso.id)
                }
            }
            .headerProminence(.increased)
        }
        .navigationTitle(categoria.nombre)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Las sesiones de una app con un sensor: a qué hora de cada día y cuánto duró cada una.
struct SesionesVista: View {
    struct Dia: Identifiable {
        let dia: Date
        let sesiones: [SesionVista]
        var id: Date { dia }
    }

    let informe: InformeVista
    let idApp: String
    let categoria: CategoriaVista
    let conEnlace: Bool
    @Environment(AlmacenInformes.self) private var almacen
    private let sesiones: [SesionVista]
    private let dias: [Dia]

    init(informe: InformeVista, idApp: String, categoria: CategoriaVista, conEnlace: Bool) {
        self.informe = informe
        self.idApp = idApp
        self.conEnlace = conEnlace
        self.categoria = categoria
        let suyas = (informe.app(idApp)?.sesiones ?? []).filter { $0.categoria == categoria }
        self.sesiones = suyas
        self.dias = Dictionary(grouping: suyas) { Formato.inicioDelDia($0.momento) }
            .map { Dia(dia: $0.key, sesiones: $0.value.sorted { $0.momento > $1.momento }) }
            .sorted { $0.dia > $1.dia }
    }

    private var tiempo: TimeInterval { sesiones.compactMap(\.duracion).reduce(0, +) }

    var body: some View {
        List {
            Section {
                if conEnlace {
                    NavigationLink(value: RutaApp(id: idApp)) { app }
                } else {
                    app
                }
                LabeledContent(L("resumen.cifra.accesos"), value: sesiones.count.formatted())
                if tiempo > 0 {
                    LabeledContent(L("sesiones.tiempo"), value: Formato.duracion(tiempo))
                }
            }
            Section {
                FranjaSesiones(dias: informe.dias, sesiones: sesiones)
            } header: {
                Text(L("sesiones.horas"))
            } footer: {
                Text(L("sesiones.madrugada"))
            }
            ForEach(dias) { dia in
                Section(Formato.diaConMes(dia.dia)) {
                    ForEach(dia.sesiones) { fila($0) }
                }
            }
        }
        .navigationTitle(categoria.nombre)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var app: some View {
        LabeledContent(L("ficha.app.titulo"), value: almacen.nombre(deId: idApp))
    }

    private func fila(_ sesion: SesionVista) -> some View {
        let partes = TextoSesion.partes(sesion)
        return LabeledContent {
            Text(partes.duracion).monospacedDigit()
        } label: {
            HStack(spacing: 6) {
                Text(partes.hora).monospacedDigit()
                if sesion.esDeMadrugada {
                    Image(systemName: "moon.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(L("madrugada.rotulo"))
                }
            }
            if let emisor = sesion.emisor {
                Text(L("sesion.emisor", emisor))
            }
        }
        .accessibilityElement(children: .combine)
    }
}
