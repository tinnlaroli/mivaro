# Código abierto

## Licencia

GPL-3.0: cualquiera puede usar, cambiar y vender la app, pero quien distribuya una versión cambiada debe publicar su código. En una app que ve tu dinero conviene que toda copia se pueda revisar.

## Qué falta para la primera versión instalable

- [x] Instalarla en un teléfono real.
- [x] Probar la detección con compras reales en un teléfono.
- [ ] Confirmar qué bancos funcionan.
- [ ] Que Play Protect no bloquee la instalación.
- [x] Firmar con una llave propia, guardada fuera del repo.
- [x] [Plantilla de hoja de cálculo](../plantilla/README.md).
- [x] Categorías editables desde la app (RF-29, RF-30).

## Lo que necesita quien colabora

| Archivo | Para qué |
|---|---|
| `README.md` | Qué hace, capturas, instalación y límites |
| `LICENSE` | Condiciones |
| `CONTRIBUTING.md` | Cómo compilar, probar y proponer cambios |
| `SECURITY.md` | Cómo avisar en privado de una falla |
| `PRIVACY.md` | Qué lee, qué guarda y qué sale del teléfono |
| `CODE_OF_CONDUCT.md` | Qué trato se espera |
| Plantilla "Agregar un banco" | Texto del aviso con datos cambiados, paquete de la app y resultado esperado |
| `plantilla/` | Hoja vacía con Resumen y un ejemplo inventado, para no depender de una hoja personal |

**La mejor puerta de entrada son los bancos.** Cada lector es una clase chica con sus pruebas: alguien puede sumar el suyo sin entender el resto.

## Distribución

| Canal | Cuándo | A considerar |
|---|---|---|
| GitHub Releases | Primera versión pública | APK firmado. Se respalda la llave fuera del repo |
| F-Droid | Después | Compila desde el código; hay que cumplir sus reglas sobre dependencias |
| Google Play | Por evaluar | Exige justificar el acceso a notificaciones y publicar política de privacidad |

**Por revisar antes de publicar:** Google anunció que pedirá verificar a quienes distribuyen apps, incluso fuera de Play Store. [F-Droid lo explica y se opone](https://f-droid.org/en/2026/02/24/open-letter-opposing-developer-verification.html). Falta confirmar en las páginas de Google cómo aplica en México.

## Compromisos con quien la use

1. Sin anuncios, sin analítica y sin servidor propio.
2. Funciona completa sin crear cuentas.
3. Los datos siempre se pueden exportar.
4. No mueve dinero, no pide contraseñas del banco ni frases de recuperación de carteras.
5. Muestra información; no recomienda comprar ni vender.
