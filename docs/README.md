# Documentos de MiVaro

App nativa para Android, de código abierto, para controlar gastos, ahorro e inversiones. Los montos y nombres de los ejemplos son inventados.

| Carpeta o documento | Qué tiene |
|---|---|
| **[Documentación técnica](tecnica/README.md)** | Requerimientos, casos de uso, arquitectura, base de datos, diagramas, interfaces y pruebas |
| [Hoja de cálculo](guias/hoja-de-calculo.md) y [precios de acciones](guias/precios-de-acciones.md) | Guías para usar la app |
| [Estado actual](estado-actual.md) | Qué existe hoy y qué no se ha comprobado |
| [Etapas](etapas.md) | En qué orden se construye |
| [Pantallas](pantallas.md) | Capturas, planos y [sistema visual](../DESIGN.md) |
| [Publicar](publicar.md) | Cómo sacar una versión, y las [novedades de cada una](versiones) |
| [Código abierto](codigo-abierto.md) | Licencia, distribución y compromisos |
| [Logo](logo/README.md) | Archivos y reglas de uso |
| [Portada](portada/portada.py) | Programa que arma las imágenes del README y la de compartir |
| [Dibujos de las guías](guias/ilustrar.py) | Programa que dibuja los pasos de las guías |

## Decisiones

| # | Decisión | Resultado |
|---|---|---|
| D1 | ¿Android o web? | Solo Android nativa. Una página web no puede leer los avisos del banco. |
| D2 | ¿Separar efectivo y tarjetas? | Sí: un saldo por cuenta. |
| D3 | ¿Cómo anotar un reembolso de amigos? | Solo la parte propia, con el total en la nota. Propuesta; falta confirmarla. |
| D4 | ¿Pedir huella al abrir? | Sí, con el PIN o patrón del teléfono como respaldo. |
| D5 | ¿Categorías fijas o editables? | Catálogos propios para categorías y grupos. |
| D6 | ¿Una o varias monedas? | Varias. Cada cuenta tiene una; el total se estima en la moneda principal. |
| D7 | ¿Para una persona o para cualquiera? | Para cualquiera: código abierto, sin datos personales y con la hoja de Google opcional. |
| D8 | ¿Ahorro e inversiones? | Sí: metas, acciones, fondos, cripto y NFT. Solo seguimiento, nunca compra ni vende. |
| D9 | Nombre y licencia | MiVaro, GPL-3.0. |
| D10 | Identidad visual | Paleta Botánica y confiable; Quicksand y Manrope. |
