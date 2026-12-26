import SwiftUI

/// Informes guardados: elegir, borrar, importar otro y comparar con el anterior.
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
            List {
                if !almacen.indice.isEmpty {
                    Section {
                        ForEach(almacen.indice) { fila($0) }
                    }
                }
                Section {
                    Button(L("informes.comparar")) {
                        Task {
                            comparacion = await almacen.compararConAnterior()
                            enComparacion = comparacion != nil
                        }
                    }
                    .disabled(almacen.anteriorAlActivo == nil)
                    .accessibilityIdentifier("informes.comparar")
                } footer: {
                    if almacen.anteriorAlActivo == nil {
                        Text(L("informes.comparar.razon"))
                    }
                }
                Section {
                    Button(L("informes.cargar.ejemplo")) {
                        almacen.cargarEjemplo()
                        cerrar()
                    }
                    .accessibilityIdentifier("informes.ejemplo")
                }
            }
            .navigationTitle(L("informes.titulo"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("comun.cerrar"), systemImage: "xmark") { cerrar() }
                        .botonDeBarra()
                        .accessibilityIdentifier("informes.cerrar")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(L("inicio.importar"), systemImage: "plus") { eligiendo = true }
                        .botonDeBarra()
                        .accessibilityIdentifier("informes.importar")
                }
            }
            .navigationDestination(isPresented: $enComparacion) {
                if let comparacion {
                    ComparacionPantalla(comparacion: comparacion)
                }
            }
            .importadorDeInformes(mostrar: $eligiendo) { direccion in
                cerrar()
                almacen.importar(direccion)
            }
        }
    }

    private func detalle(_ entrada: EntradaIndice) -> String {
        entrada.esEjemplo
            ? L("ejemplo.titulo")
            : L("informes.detalle", Ln("apps.cuenta", entrada.apps), Formato.diaCorto(entrada.importado))
    }

    private func fila(_ entrada: EntradaIndice) -> some View {
        let esActivo = almacen.activo?.id == entrada.id
        return Button {
            Task {
                await almacen.activar(entrada.id)
                cerrar()
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Formato.periodo(entrada.desde, entrada.hasta))
                        .foregroundStyle(Color.primary)
                    Text(detalle(entrada))
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if esActivo {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(esActivo ? [.isSelected] : [])
        .accessibilityIdentifier("informes.fila")
        // Sin `role: .destructive`: con él, la lista quita la fila antes de confirmar.
        .swipeActions(edge: .trailing) {
            Button(L("informes.borrar.confirmar"), systemImage: "trash") { porBorrar = entrada }
                .tint(.red)
        }
        .contextMenu {
            Button(L("informes.borrar"), systemImage: "trash", role: .destructive) { porBorrar = entrada }
        }
        .confirmationDialog(L("informes.borrar.titulo"), isPresented: confirmando(entrada), titleVisibility: .visible) {
            Button(L("informes.borrar"), role: .destructive) {
                Task { await almacen.borrar(entrada.id) }
                porBorrar = nil
            }
            .accessibilityIdentifier("informes.borrar.confirmar")
            Button(L("comun.cancelar"), role: .cancel) { porBorrar = nil }
        } message: {
            Text(L("informes.borrar.texto"))
        }
    }
}

/// Qué hay de nuevo en el informe activo frente al anterior.
struct ComparacionPantalla: View {
    let comparacion: ComparacionVista
    @Environment(AlmacenInformes.self) private var almacen

    private var periodos: String {
        L(
            "comparacion.cabecera",
            Formato.periodoCorto(comparacion.nuevo.desde, comparacion.nuevo.hasta),
            Formato.periodoCorto(comparacion.anterior.desde, comparacion.anterior.hasta)
        )
    }

    var body: some View {
        Group {
            if comparacion.sinCambios {
                ContentUnavailableView {
                    Label(L("comparacion.vacio.titulo"), systemImage: "equal.circle")
                        .accessibilityIdentifier("comparacion.vacio")
                } description: {
                    Text(L("comparacion.vacio.texto", periodos))
                }
            } else {
                List {
                    if !comparacion.appsNuevas.isEmpty {
                        Section(L("comparacion.seccion.apps")) {
                            ForEach(comparacion.appsNuevas, id: \.self) { Text(almacen.nombre(deId: $0)) }
                        }
                    }
                    if !comparacion.sensoresNuevos.isEmpty {
                        Section(L("comparacion.seccion.sensores")) {
                            ForEach(comparacion.sensoresNuevos) { cambio in
                                FilaTexto(
                                    titulo: almacen.nombre(deId: cambio.app),
                                    detalle: Formato.lista(cambio.categorias.map(\.nombre))
                                )
                            }
                        }
                    }
                    if !comparacion.rastreoNuevo.isEmpty {
                        Section {
                            ForEach(comparacion.rastreoNuevo) { cambio in
                                FilaTexto(
                                    titulo: almacen.nombre(deId: cambio.app),
                                    detalle: cambio.elementos.joined(separator: "\n")
                                )
                            }
                        } header: {
                            Text(L("comparacion.seccion.rastreo"))
                        } footer: {
                            Text(periodos)
                        }
                    }
                }
            }
        }
        .navigationTitle(L("comparacion.titulo"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
