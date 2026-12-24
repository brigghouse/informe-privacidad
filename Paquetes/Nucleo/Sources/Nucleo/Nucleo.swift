import Foundation

/// Datos fijos del paquete. El resto del núcleo (lector, sesiones, clasificador, análisis,
/// exportación y persistencia) llega con las tareas T4 a T8 del plan.
public enum Nucleo {
    /// Extensión de los ficheros que exporta el «Informe de privacidad de las apps» de iOS.
    public static let extensionInforme = "ndjson"

    /// Identificador del tipo de documento que la app declara en su Info.plist.
    public static let tipoDocumento = "com.brighouse.reguero.ndjson"
}
