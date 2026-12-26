import SwiftUI

/// P9: una sección por categoría presente, con accesos por día y apps ordenadas por tiempo.
struct SensoresVista: View {
    struct UsoApp: Identifiable {
        let id: String
        let veces: Int
        let tiempo: TimeInterval
        let madrugada: Bool
    }

    struct Grupo: Identifiable {
        let categoria: CategoriaVista
        let sesiones: [SesionVista]
        let apps: [UsoApp]
        var id: String { categoria.clave }
    }

    let informe: InformeVista
    @Environment(AlmacenInformes.self) private var almacen

    private var grupos: [Grupo] {
        var porCategoria: [CategoriaVista: [SesionVista]] = [:]
        for sesion in informe.sesiones {
            porCategoria[sesion.categoria, default: []].append(sesion)
        }
        return porCategoria.map { (categoria, sesiones) -> Grupo in
            var porApp: [String: [SesionVista]] = [:]
            for sesion in sesiones {
                porApp[sesion.app, default: []].append(sesion)
            }
            let apps = porApp.map { id, suyas in
                UsoApp(
                    id: id, veces: suyas.count,
                    tiempo: suyas.compactMap(\.duracion).reduce(0, +),
                    madrugada: suyas.contains { $0.esDeMadrugada }
                )
            }
            .sorted {
                if $0.tiempo != $1.tiempo { return $0.tiempo > $1.tiempo }
                if $0.veces != $1.veces { return $0.veces > $1.veces }
                return $0.id < $1.id
            }
            return Grupo(categoria: categoria, sesiones: sesiones, apps: apps)
        }
        .sorted {
            $0.sesiones.count != $1.sesiones.count
                ? $0.sesiones.count > $1.sesiones.count : $0.categoria.clave < $1.categoria.clave
        }
    }

    private func titular(_ grupo: Grupo) -> String {
        let frase = Ln("sensores.titular", grupo.sesiones.count, grupo.categoria.nombreEnFrase)
            + " " + Ln("sensores.titular.apps", grupo.apps.count)
        // En inglés la frase empieza por el nombre del sensor, que está en minúscula.
        return frase.prefix(1).uppercased() + frase.dropFirst()
    }

    var body: some View {
        let lista = grupos
        return Lienzo {
            if lista.isEmpty {
                EstadoVacio(titulo: L("sensores.vacio.titulo"), texto: L("sensores.vacio.texto"), id: "sensores.vacio")
            } else {
                ForEach(lista) { grupo in
                    Seccion(grupo.categoria.nombre, simbolo: grupo.categoria.simbolo) {
                        Text(titular(grupo))
                        .tipo(.titular)
                        .foregroundStyle(Color.tinta)
                        .padding(.bottom, 12)
                        .accessibilityIdentifier("sensores.titular." + grupo.categoria.clave)

                        BarrasDia(categoria: grupo.categoria, dias: informe.dias, sesiones: grupo.sesiones)

                        ForEach(grupo.apps) { uso in
                            NavigationLink(value: RutaApp(id: uso.id)) {
                                FilaNavegable {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(almacen.nombre(deId: uso.id))
                                            .tipo(.cuerpoFuerte)
                                            .foregroundStyle(Color.tinta)
                                        Text(
                                            uso.tiempo > 0
                                                ? Ln("veces", uso.veces) + " · " + Formato.duracion(uso.tiempo)
                                                : Ln("veces", uso.veces)
                                        )
                                        .tipo(.nota)
                                        .foregroundStyle(Color.tinta2)
                                        if uso.madrugada {
                                            HStack(spacing: 4) {
                                                Image(systemName: "moon.stars")
                                                    .accessibilityHidden(true)
                                                Text(L("madrugada.rotulo"))
                                            }
                                            .font(Tipo.pie.fuente)
                                            .foregroundStyle(Color.tinta2)
                                        }
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
        }
        .navigationTitle(L("pestana.sensores"))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("sensores")
    }
}
