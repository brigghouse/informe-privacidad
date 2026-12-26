import SwiftUI

/// P6: ficha de una app. Sensores con sesiones y duración, dominios con señales y qué puedes hacer.
struct FichaAppVista: View {
    let informe: InformeVista
    let idApp: String
    @Environment(AlmacenInformes.self) private var almacen
    @State private var renombrando = false
    @State private var borrador = ""

    private var vecesMaximas: Int { informe.dominios.map(\.veces).max() ?? 1 }

    var body: some View {
        Lienzo {
            if let app = informe.app(idApp) {
                cabecera(app)
                Seccion(L("ficha.app.seccion.sensores")) {
                    if app.sesiones.isEmpty {
                        Text(L("ficha.app.sin.sensores"))
                            .tipo(.cuerpo)
                            .foregroundStyle(Color.tinta2)
                    } else {
                        ForEach(app.categorias, id: \.self) { categoria in
                            BloqueSensor(
                                categoria: categoria,
                                sesiones: app.sesiones.filter { $0.categoria == categoria },
                                dias: informe.dias
                            )
                        }
                    }
                }
                Seccion(L("ficha.app.seccion.dominios")) {
                    if app.dominios.isEmpty {
                        Text(L("ficha.app.sin.dominios"))
                            .tipo(.cuerpo)
                            .foregroundStyle(Color.tinta2)
                    } else {
                        ForEach(app.dominios, id: \.self) { nombre in
                            if let dominio = informe.dominio(nombre) {
                                FilaDominio(dominio: dominio, soloApp: app.id, senalesDeLaApp: app.senales[nombre])
                            }
                        }
                    }
                }
                Seccion(L("ficha.app.seccion.hacer")) {
                    ForEach(1...4, id: \.self) { numero in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(numero.formatted() + ".")
                                .tipo(.cuerpoFuerte)
                                .foregroundStyle(Color.tinta)
                                .frame(minWidth: 20, alignment: .leading)
                            Text(L("ficha.app.hacer.\(numero)"))
                                .tipo(.cuerpo)
                                .foregroundStyle(Color.tinta)
                        }
                        .padding(.bottom, 12)
                        .accessibilityElement(children: .combine)
                    }
                }
            } else {
                EstadoVacio(titulo: L("ficha.app.falta.titulo"), texto: L("ficha.app.falta.texto"), id: "app.ficha.vacio")
            }
        }
        .navigationTitle(L("ficha.app.titulo"))
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("app.ficha")
        .alert(L("ficha.app.renombrar"), isPresented: $renombrando) {
            TextField(L("ficha.app.renombrar.campo"), text: $borrador)
                .accessibilityIdentifier("app.ficha.alias")
            Button(L("comun.guardar")) {
                almacen.renombrar(idApp, como: borrador)
            }
            Button(L("comun.cancelar"), role: .cancel) {}
        } message: {
            Text(L("ficha.app.renombrar.texto"))
        }
    }

    private func cabecera(_ app: AppVista) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(almacen.nombre(de: app))
                    .tipo(.titulo)
                    .foregroundStyle(Color.tinta)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("app.ficha.nombre")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    borrador = almacen.nombre(de: app)
                    renombrando = true
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 17))
                        .foregroundStyle(Color.tinte)
                        .frame(width: Medida.tactil, height: Medida.tactil)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("ficha.app.renombrar"))
                .accessibilityIdentifier("app.ficha.renombrar")
            }
            TextoDominio(texto: app.id, color: .tinta3, enLista: false)
            HileraReguero(puntos: app.reguero, vecesMaximas: vecesMaximas, escala: 1.5)
                .padding(.vertical, 8)
            Text(
                app.dominios.isEmpty
                    ? L("ficha.app.sin.dominios")
                    : L("ficha.app.frase", app.dominios.count.formatted(), app.dominiosRastreo.formatted())
            )
            .tipo(.cuerpo)
            .foregroundStyle(Color.tinta)
            .accessibilityIdentifier("app.ficha.frase")
        }
        .padding(.bottom, 32)
    }
}

/// Una categoría de sensor dentro de la ficha de app: resumen plegable, franja y sesiones.
struct BloqueSensor: View {
    let categoria: CategoriaVista
    let sesiones: [SesionVista]
    let dias: [Date]
    @State private var abierto = false
    @State private var todas = false

    private var tiempo: TimeInterval { sesiones.compactMap(\.duracion).reduce(0, +) }
    private var ultima: Date? { sesiones.map(\.momento).max() }
    private var madrugada: Int { sesiones.filter(\.esDeMadrugada).count }

    private var resumen: String {
        tiempo > 0
            ? Ln("veces", sesiones.count) + " · " + Formato.duracion(tiempo)
            : Ln("veces", sesiones.count)
    }

    private var titular: String {
        // Sin duraciones conocidas no se dice «0 s en total».
        var frase = tiempo > 0
            ? Ln("sensor.titular", sesiones.count, categoria.nombreEnFrase, Formato.duracion(tiempo))
            : Ln("sensor.titular.sintiempo", sesiones.count, categoria.nombreEnFrase)
        if madrugada > 0 {
            frase += " " + Ln("sensor.titular.madrugada", madrugada)
        }
        return frase
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DisclosureGroup(isExpanded: $abierto) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(titular)
                        .tipo(.nota)
                        .foregroundStyle(Color.tinta)
                    FranjaSesiones(dias: dias, sesiones: sesiones)
                    let ordenadas = sesiones.sorted { $0.momento > $1.momento }
                    // Perezoso: una app de mapas puede tener miles de sesiones.
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(todas ? ordenadas : Array(ordenadas.prefix(20))) { sesion in
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(TextoSesion.linea(sesion))
                                    .tipo(.nota)
                                    .foregroundStyle(Color.tinta)
                                if sesion.esDeMadrugada {
                                    Image(systemName: "moon.stars")
                                        .font(Tipo.pie.fuente)
                                        .foregroundStyle(Color.tinta2)
                                        .accessibilityLabel(L("madrugada.rotulo"))
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    if ordenadas.count > 20 && !todas {
                        Enlace(titulo: L("sensor.sesiones.todas", ordenadas.count.formatted()), id: "sensor.sesiones.todas") {
                            todas = true
                        }
                    }
                }
                .padding(.top, 12)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: categoria.simbolo)
                            .font(Tipo.titular.fuente)
                            .foregroundStyle(Color.tinta2)
                            .accessibilityHidden(true)
                        Text(categoria.nombre)
                            .tipo(.titular)
                            .foregroundStyle(Color.tinta)
                    }
                    Text(resumen)
                        .tipo(.nota)
                        .foregroundStyle(Color.tinta2)
                    if let ultima {
                        HStack(spacing: 4) {
                            Text(L("sensor.ultima", Formato.diaYHora(ultima)))
                            if madrugada > 0 {
                                Image(systemName: "moon.stars")
                                    .accessibilityLabel(L("madrugada.rotulo"))
                            }
                        }
                        .font(Tipo.pie.fuente)
                        .foregroundStyle(Color.tinta3)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: Medida.tactil, alignment: .leading)
                .accessibilityElement(children: .combine)
                // En el rótulo y no en el grupo: puesto fuera, sustituía al de todo lo desplegado.
                .accessibilityIdentifier("app.ficha.sensor." + categoria.clave)
            }
            .tint(Color.tinta2)
            .padding(.vertical, 12)
            Separador()
        }
    }
}
