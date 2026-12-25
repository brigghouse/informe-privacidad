import Foundation

/// Elige el motor de la app. Mientras el paquete Nucleo no ofrezca análisis y persistencia, la app
/// funciona con el motor de muestra en memoria; el adaptador de Nucleo se enchufa aquí.
enum FabricaMotor {
    static func crear() -> any MotorInformes {
        MotorDeMuestra()
    }
}
