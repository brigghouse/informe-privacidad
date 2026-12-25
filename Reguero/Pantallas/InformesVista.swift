import SwiftUI

/// P10: historial de informes guardados. Elegir el activo, borrar con confirmación, importar otro
/// y comparar el activo con el anterior.
struct InformesVista: View {
    @Environment(AlmacenInformes.self) private var almacen
    @Environment(\.dismiss) private var cerrar
    @State private var eligiendo = false
    @State private var porBorrar: EntradaIndice?
    @State private var comparacion: ComparacionVista?
    @State private var enComparacion = false

    private func confirmando(_ entrada: EntradaIndice) -> Binding<Bool> {
        Binding(get: { porBorrar?.id == entrada.id }, set: { if !$0 { porBorrar = nil } })
    }

    var body: some View {
        NavigationStack {
            Lienzo {
                if almacen.indice.isEmpty {
                    EstadoVacio(titulo: L("informes.vacio.titulo"), texto: L("informes.vacio.texto"), id: "informes.vacio")
                }
                ForEach(almacen.indice) { entrada in
                    fila(entrada)
                }
                BotonSecundario(titulo: L("informes.comparar"), id: "informes.comparar") {
                    Task {
                        comparacion = await almacen.compararConAnterior()
                        enComparacion = comparacion != nil
                    }
                }
                .disabled(almacen.anteriorAlActivo == nil)
                .padding(.top, 24)
                if almacen.anteriorAlActivo == nil {
                    Text(L("informes.comparar.razon"))
                        .tipo(.pie)
                        .foregroundStyle(Color.tinta3)
                        .padding(.top, 8)
                }
                BotonSecundario(titulo: L("inicio.ejemplo"), id: "informes.ejemplo") {
                    almacen.cargarEjemplo()
                    cerrar()
                }
                .padding(.top, 12)
            }
            .navigationTitle(L("informes.titulo"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(L("comun.cerrar")) { cerrar() }
                        .accessibilityIdentifier("informes.cerrar")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        eligiendo = true
                    } label: {
                        Image(systemName: "square.and.arrow.down")
                    }
                    .accessibilityLabel(L("inicio.importar"))
                    .accessibilityIdentifier("informes.importar")
                }
            }
            .navigationDestination(isPresented: $enComparacion) {
                if let comparacion {
                    ComparacionVistaPantalla(comparacion: comparacion)
                }
            }
            .importadorDeInformes(mostrar: $eligiendo) { direccion in
                cerrar()
                almacen.importar(direccion)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("informes")
    }

    private func fila(_ entrada: EntradaIndice) -> some View {
        let esActivo = almacen.activo?.id == entrada.id
        return VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                Button {
                    Task { await almacen.activar(entrada.id) }
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(esActivo ? Color.tinte : Color.clear)
                            .frame(width: 10, height: 10)
                            .padding(.top, 6)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(Formato.periodoCorto(entrada.desde, entrada.hasta))
                                .tipo(.titular)
                                .foregroundStyle(Color.tinta)
                            Text(
                                L("informes.importado", Formato.diaCorto(entrada.importado))
                                    + " · " + Ln("informes.apps", entrada.apps)
                            )
                            .tipo(.nota)
                            .foregroundStyle(Color.tinta2)
                            HStack(spacing: 8) {
                                if esActivo {
                                    Text(L("informes.activo"))
                                        .font(Tipo.pie.fuente)
                                        .foregroundStyle(Color.tinta2)
                                }
                                if entrada.esEjemplo {
                                    Text(L("informes.ejemplo"))
                                        .comoRotulo()
                                        .foregroundStyle(Color.tinta2)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(esActivo ? [.isSelected] : [])
                .accessibilityIdentifier("informes.fila")

                Button {
                    porBorrar = entrada
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 17))
                        .foregroundStyle(Color.oxido)
                        .frame(width: Medida.tactil, height: Medida.tactil)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("informes.borrar"))
                .accessibilityIdentifier("informes.borrar")
                .confirmationDialog(L("informes.borrar.titulo"), isPresented: confirmando(entrada), titleVisibility: .visible) {
                    Button(L("informes.borrar.confirmar"), role: .destructive) {
                        Task { await almacen.borrar(entrada.id) }
                        porBorrar = nil
                    }
                    .accessibilityIdentifier("informes.borrar.confirmar")
                    Button(L("comun.cancelar"), role: .cancel) {
                        porBorrar = nil
                    }
                } message: {
                    Text(L("informes.borrar.texto"))
                }
            }
            .padding(.vertical, 12)
            .frame(minHeight: Medida.filaMinima)
            Separador()
        }
    }
}

/// P11: qué hay de nuevo en el informe activo frente al anterior.
struct ComparacionVistaPantalla: View {
    let comparacion: ComparacionVista
    @Environment(AlmacenInformes.self) private var almacen

    var body: some View {
        Lienzo {
            Text(
                L(
                    "comparacion.cabecera",
                    Formato.periodoCorto(comparacion.nuevo.desde, comparacion.nuevo.hasta),
                    Formato.periodoCorto(comparacion.anterior.desde, comparacion.anterior.hasta)
                )
            )
            .tipo(.nota)
            .foregroundStyle(Color.tinta2)
            .padding(.bottom, 24)

            if comparacion.sinCambios {
                EstadoVacio(
                    titulo: L("comparacion.vacio.titulo"), texto: L("comparacion.vacio.texto"),
                    id: "comparacion.vacio"
                )
            } else {
                if !comparacion.appsNuevas.isEmpty {
                    Seccion(L("comparacion.seccion.apps")) {
                        ForEach(comparacion.appsNuevas, id: \.self) { id in
                            nuevo(almacen.nombre(deId: id), mono: false)
                        }
                    }
                }
                if !comparacion.rastreoNuevo.isEmpty {
                    Seccion(L("comparacion.seccion.rastreo")) {
                        ForEach(comparacion.rastreoNuevo) { cambio in
                            Text(almacen.nombre(deId: cambio.app))
                                .tipo(.cuerpoFuerte)
                                .foregroundStyle(Color.tinta)
                                .padding(.bottom, 4)
                            ForEach(cambio.elementos, id: \.self) { dominio in
                                nuevo(dominio, mono: true)
                            }
                        }
                    }
                }
                if !comparacion.sensoresNuevos.isEmpty {
                    Seccion(L("comparacion.seccion.sensores")) {
                        ForEach(comparacion.sensoresNuevos) { cambio in
                            nuevo(
                                almacen.nombre(deId: cambio.app) + ": "
                                    + Formato.lista(cambio.categorias.map(\.nombre)),
                                mono: false
                            )
                        }
                    }
                }
            }
        }
        .navigationTitle(L("comparacion.titulo"))
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("comparacion")
    }

    private func nuevo(_ texto: String, mono: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: "+")
                .tipo(.cuerpoFuerte)
                .foregroundStyle(Color.tinta)
                .accessibilityHidden(true)
            if mono {
                TextoDominio(texto: texto, enLista: false)
            } else {
                Text(texto)
                    .tipo(.cuerpo)
                    .foregroundStyle(Color.tinta)
            }
        }
        .padding(.bottom, 8)
    }
}
