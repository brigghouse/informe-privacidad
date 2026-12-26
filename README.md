# Reguero

App de iPhone que lee el fichero del **Informe de privacidad de las apps** de iOS (lo exportas tú
desde Ajustes) y lo explica en lenguaje claro: qué app usó qué sensor o dato, cuándo, y con qué
dominios habló.

Gratis, sin cuentas, sin analítica y sin conexión a internet. Español e inglés.

> **Estado:** funciona completa en el simulador, con un informe de ejemplo. Falta probarla con un
> informe exportado desde un iPhone real y publicarla.

## Qué no hace

- No lee el informe por sí sola ni vigila nada en tiempo real: iOS no lo permite.
- No bloquea rastreadores ni cambia ajustes.
- No sabe qué datos se enviaron a un dominio, solo que hubo conexión.

## Estructura

| Ruta | Qué es |
|---|---|
| `project.yml` | Proyecto de XcodeGen. El `.xcodeproj` se genera y no se guarda en git |
| `Reguero/` | App SwiftUI (iOS 17, solo iPhone). `Recursos/` lleva los textos (`Localizable.xcstrings`), los recursos gráficos y `PrivacyInfo.xcprivacy` |
| `Paquetes/Nucleo/` | Paquete Swift local con la lógica, solo Foundation, con sus pruebas |
| `RegueroUITests/` | Pruebas de interfaz |
| `Diseno/` | Material del diseño |
| `.github/workflows/ci.yml` | Compila para el simulador y pasa las pruebas en `macos-26` |
| `.github/workflows/iphone-lab.yml` | Abre la app en un iPhone simulado para verla desde el navegador |

Identificador de la app: `com.brighouse.reguero`. Tipo de documento que acepta:
`com.brighouse.reguero.ndjson` (ficheros `.ndjson`).

## Compilar

Hace falta un Mac con Xcode 26 y [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
swift test --package-path Paquetes/Nucleo
xcodegen generate
xcodebuild test -project Reguero.xcodeproj -scheme Reguero \
  -destination 'platform=iOS Simulator,name=iPhone 13'
```

Sin Mac: cada push a `main` lanza el flujo `ci` en GitHub Actions.

## Licencia

Código bajo licencia MIT (ver `LICENSE`). Los datos de `Paquetes/Nucleo/Sources/Nucleo/Recursos/`
**no son MIT**: `rastreo.txt` y `publicidad.txt` derivan de EasyPrivacy y EasyList y van bajo
CC BY-SA 3.0; `sufijos.txt` es la Public Suffix List (MPL-2.0). Detalle y atribuciones en
[`LICENCIAS-DATOS.md`](Paquetes/Nucleo/LICENCIAS-DATOS.md). El glifo del icono es de Material Symbols (Apache 2.0).
