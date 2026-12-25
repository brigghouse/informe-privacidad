import Foundation

/// Lo que la interfaz necesita de la lógica. Lo implementa el adaptador del paquete Nucleo;
/// las pruebas y las vistas previas pueden usar otro.
protocol MotorInformes: Sendable {
    /// Informes guardados, del más reciente al más antiguo.
    func indice() async -> [EntradaIndice]
    func cargar(_ id: UUID) async throws -> InformeVista
    /// Lee un fichero exportado por iOS, lo guarda y lo devuelve analizado.
    /// `progreso` recibe bytes leídos y bytes totales. Respeta la cancelación de la tarea.
    /// Lanza `ErrorImportacion` en los cuatro casos que la interfaz sabe explicar.
    func importar(
        _ fichero: URL, ahora: Date,
        progreso: @escaping @Sendable (Int64, Int64) -> Void
    ) async throws -> InformeVista
    /// Carga el informe de ejemplo incluido, con las fechas desplazadas para acabar ayer.
    func importarEjemplo(ahora: Date) async throws -> InformeVista
    func borrar(_ id: UUID) async
    func borrarTodo() async
    func comparar(_ nuevo: UUID, con anterior: UUID) async throws -> ComparacionVista
    /// Escribe los tres ficheros de exportación en una carpeta temporal.
    func exportar(_ id: UUID, alias: [String: String]) async throws -> [FicheroExportado]
    func fuentes() async -> [FuenteDatos]
}
