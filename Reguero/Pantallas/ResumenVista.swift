import SwiftUI

/// P4: periodo, cuatro cifras, matriz de sensores, apps con más rastreo y lo más llamativo.
struct ResumenVista: View {
    let informe: InformeVista
    @Environment(AlmacenInformes.self) private var almacen
    @Environment(Navegacion.self) private var navegacion
    @Environment(\.dynamicTypeSize) private var tamanoTipo
    @State private var enInformes = false
    @State private var enAjustes = false
    @State private var enExportar = false
    @State private var enQueNoDice = false

    private var vecesMaximas: Int { informe.dominios.map(\.veces).max() ?? 1 }

    private var conRastreo: [AppVista] {
        informe.apps
            .filter { $0.dominiosRastreo > 0 }
            .sorted {
                $0.dominiosRastreo != $1.dominiosRastreo
                    ? $0.dominiosRastreo > $1.dominiosRastreo : $0.accesos > $1.accesos
            }
    }

    var body: some View {
        Lienzo {
            Text(L("resumen.periodo", Formato.periodo(informe.desde, informe.hasta), Formato.diaCorto(informe.importado)))
                .tipo(.nota)
                .foregroundStyle(Color.tinta2)
                .padding(.bottom, 16)
                .accessibilityIdentifier("resumen.periodo")

            if let lineas = almacen.avisoLineas {
                Aviso(tipo: .informativo, texto: Ln("resumen.aviso.lineas", lineas)) {
                    almacen.avisoLineas = nil
                }
                .padding(.bottom, 16)
            }

            cifras
                .padding(.bottom, 32)

            Seccion(L("resumen.seccion.sensores", informe.dias.count.formatted())) {
                MatrizSensores(informe: informe)
            }

            Seccion(L("resumen.seccion.apps")) {
                if conRastreo.isEmpty {
                    Text(L("resumen.apps.ninguna"))
                        .tipo(.cuerpo)
                        .foregroundStyle(Color.tinta2)
                } else {
                    ForEach(conRastreo.prefix(5)) { app in
                        FilaApp(app: app, vecesMaximas: vecesMaximas)
                    }
                }
                Enlace(titulo: L("resumen.apps.todas"), id: "resumen.apps.todas") {
                    navegacion.pestana = .apps
                }
                .padding(.top, 4)
            }

            if !informe.hallazgos.isEmpty {
                Seccion(L("resumen.seccion.hallazgos"), id: "resumen.hallazgos") {
                    ForEach(informe.hallazgos) { hallazgo in
                        FilaHallazgo(hallazgo: hallazgo, informe: informe)
                    }
                }
            }

            Enlace(titulo: L("ajustes.quenodice"), id: "resumen.quenodice") {
                enQueNoDice = true
            }
        }
        .navigationTitle(L("pestana.resumen"))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("resumen")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    enExportar = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel(L("exportar.titulo"))
                .accessibilityIdentifier("resumen.exportar")
                Button {
                    enInformes = true
                } label: {
                    Image(systemName: "tray.full")
                }
                .accessibilityLabel(L("informes.titulo"))
                .accessibilityIdentifier("resumen.informes")
                Button {
                    enAjustes = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel(L("ajustes.titulo"))
                .accessibilityIdentifier("resumen.ajustes")
            }
        }
        .sheet(isPresented: $enInformes) {
            InformesVista()
                .environment(almacen)
        }
        .sheet(isPresented: $enAjustes) {
            AjustesVista()
                .environment(almacen)
        }
        .sheet(isPresented: $enExportar) {
            ExportarVista()
                .environment(almacen)
                .presentationDetents([.medium, .large])
        }
        .onChange(of: almacen.importacionesIniciadas) {
            enInformes = false
            enAjustes = false
            enExportar = false
        }
        .navigationDestination(isPresented: $enQueNoDice) {
            TextoLargoVista(titulo: L("ajustes.quenodice"), id: "quenodice", parrafos: Textos.queNoDice)
        }
    }

    private var cifras: some View {
        let columnas = tamanoTipo >= .accessibility1
            ? [GridItem(.flexible())]
            : [GridItem(.flexible(), spacing: 8), GridItem(.flexible())]
        return LazyVGrid(columns: columnas, spacing: 8) {
            Casilla(cifra: informe.apps.count, etiqueta: L("resumen.cifra.apps"), id: "resumen.cifra.apps")
            Casilla(cifra: informe.totalAccesos, etiqueta: L("resumen.cifra.accesos"), id: "resumen.cifra.accesos")
            Casilla(cifra: informe.dominios.count, etiqueta: L("resumen.cifra.dominios"), id: "resumen.cifra.dominios")
            Casilla(
                cifra: informe.totalRastreo, etiqueta: L("resumen.cifra.rastreo"), conGlifo: true,
                id: "resumen.cifra.rastreo"
            )
        }
    }
}

/// Un hallazgo: el hecho en negrita y el matiz en condicional. Nunca alarma.
struct FilaHallazgo: View {
    let hallazgo: HallazgoVista
    let informe: InformeVista
    @Environment(AlmacenInformes.self) private var almacen

    private var nombreApp: String {
        hallazgo.app.map { almacen.nombre(deId: $0) } ?? ""
    }

    private var hecho: String {
        let valor = Int(hallazgo.valor)
        switch hallazgo.regla {
        case .masRastreo:
            return Ln("hallazgo.masRastreo", valor, nombreApp)
        case .madrugada:
            return L("hallazgo.madrugada", nombreApp, hallazgo.categoria?.nombreEnFrase ?? L("hallazgo.un.sensor"))
        case .muchaUbicacion:
            return Ln("hallazgo.muchaUbicacion", valor, nombreApp)
        case .sesionLarga:
            return L(
                "hallazgo.sesionLarga", nombreApp, hallazgo.categoria?.nombreEnFrase ?? L("hallazgo.un.sensor"),
                Formato.duracion(hallazgo.valor)
            )
        case .dominioComun:
            return Ln("hallazgo.dominioComun", valor, hallazgo.dominio ?? "")
        case .sinRastreo:
            return Ln("hallazgo.sinRastreo", valor)
        }
    }

    private var matiz: String { L("hallazgo." + hallazgo.regla.rawValue + ".matiz") }

    var body: some View {
        if let app = hallazgo.app, informe.app(app) != nil {
            NavigationLink(value: RutaApp(id: app)) {
                FilaNavegable { contenido }
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
        } else if let dominio = hallazgo.dominio, informe.dominio(dominio) != nil {
            NavigationLink(value: RutaDominio(registrable: dominio)) {
                FilaNavegable { contenido }
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
        } else {
            VStack(spacing: 0) {
                contenido
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, minHeight: Medida.filaMinima, alignment: .leading)
                Separador()
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var contenido: some View {
        HStack(alignment: .top, spacing: 12) {
            glifo
                .frame(width: 24, alignment: .center)
                .padding(.top, 2)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(hecho)
                    .tipo(.cuerpoFuerte)
                    .foregroundStyle(Color.tinta)
                    .multilineTextAlignment(.leading)
                Text(matiz)
                    .tipo(.nota)
                    .foregroundStyle(Color.tinta2)
                    .multilineTextAlignment(.leading)
            }
        }
    }

    @ViewBuilder
    private var glifo: some View {
        switch hallazgo.regla {
        case .masRastreo, .dominioComun:
            Circle()
                .fill(Color.tinteMarca)
                .frame(width: 14, height: 14)
        case .sinRastreo:
            GlifoSenal(senal: nil)
        case .madrugada, .muchaUbicacion, .sesionLarga:
            Image(systemName: hallazgo.categoria?.simbolo ?? "moon.stars")
                .font(.system(size: 20))
                .foregroundStyle(Color.tinta2)
        }
    }
}
