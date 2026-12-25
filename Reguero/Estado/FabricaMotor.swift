import Foundation

/// Elige el motor de la app: el adaptador del paquete Nucleo. Si no se pudiera preparar la
/// carpeta de informes, la app sigue arrancando con el motor de muestra en memoria.
enum FabricaMotor {
    static func crear() -> any MotorInformes {
        if let motor = try? MotorNucleo.porDefecto() {
            return motor
        }
        return MotorDeMuestra()
    }
}
