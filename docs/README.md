# Diseño de MiVaro

App nativa para Android, de código abierto, para controlar gastos, ahorro e inversiones. Los montos y nombres de los ejemplos son inventados.

1. [Estado actual](1-estado-actual.md): qué existe hoy y qué no se ha comprobado.
2. [Requerimientos](2-requerimientos.md): qué debe hacer y cómo se sabe que cumple.
3. [Base de datos](3-base-de-datos.md): esquema, reglas y [SQL](../android/app/src/main/sqldelight/io/github/tinnlaroli/mivaro/datos/sql/Esquema.sq).
4. [Arquitectura y patrones](4-arquitectura.md): capas, patrones de diseño, precios, contrato con la hoja y seguridad.
5. [Diagramas UML](5-uml.md): casos de uso, clases, secuencia, estados, actividad y despliegue.
6. [Pantallas](6-pantallas.md): mockups y [sistema visual](../DESIGN.md).
7. [Etapas](7-etapas.md): en qué orden construirla.
8. [Código abierto](8-codigo-abierto.md): distribución, privacidad y qué falta.
9. [Logo](logo/README.md): archivos y reglas de uso.

Para ver todos los diagramas ya dibujados, abre [diagramas.html](diagramas.html).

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
