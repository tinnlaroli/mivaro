# Etapas

Cada etapa termina con algo que se puede usar y comprobar. Primero lo diario; ahorro e inversiones llegan sobre una base que ya cuadra.

| Etapa | Qué incluye | Termina cuando |
|---|---|---|
| 1. Validar en el Galaxy A35 | Instalar la versión 0.1, dar permisos y juntar avisos reales de cada banco, sin datos personales | Se sabe qué bancos se pueden detectar y sus textos ya son pruebas (RF-10, RF-11) |
| 2. Base y capas | Esquema 2, migración, repositorios, puente y lectores separados | La app hace lo mismo que hoy sobre la base nueva y las pruebas pasan (RF-01 a RF-04, RF-16 a RF-18, RF-28) |
| 3. Catálogos, cuentas y decisiones | Categorías propias, cuentas, mover, ¿Qué fue?, deshacer y cuadrar | Las cuentas suman el total y cada decisión se revierte (RF-06 a RF-09, RF-12 a RF-15, RF-29 a RF-32, RF-34) |
| 4. Pantallas, huella y respaldo | `DESIGN.md` en Flutter, bloqueo, buscar, exportar y restaurar | Anotar toma menos de 10 segundos y un teléfono nuevo recupera todo (RF-05, RF-19, RF-20, RF-23 a RF-25, RF-50, RF-52) |
| 5. Hoja real | Probar con una copia y después con la original; sumar meses nuevos | Una semana sin diferencias entre app y hoja (RF-26, RF-27) |
| 6. Publicar | Llave de firma, plantilla de hoja y primera versión instalable | Alguien ajeno la instala y anota su primer gasto sin ayuda ([lista](codigo-abierto.md)) |
| 7. Ahorro, monedas y control mensual | Metas, divisas, crédito, límites y fijos | Un mes completo cuadra sin ajustes (RF-21, RF-22, RF-33, RF-35 a RF-42) |
| 8. Inversiones | Activos, operaciones, precios y patrimonio | Las cantidades coinciden con las de la casa de bolsa y la cartera (RF-43 a RF-49) |
| 9. Libros separados | Un archivo por libro | Dos libros no comparten nada (RF-51) |

La etapa 1 va primero porque puede cambiar lo demás: si un banco no avisa con monto, para ese banco habría que anotar a mano.

**Avance:** la etapa 2 está lista. De las siguientes ya se adelantaron las pantallas principales, la búsqueda, los límites, deshacer, las tarjetas y cómo cuadrarlas, las categorías y grupos propios, las metas de ahorro, los pagos fijos, la huella, el respaldo cifrado, los primeros pasos, las inversiones con buscador, seguimiento e historial de precios, la importación desde Excel, la plantilla y el instalador firmado. La etapa 1 va a la mitad: ya se detectan y registran compras reales; falta saber qué bancos funcionan y convertir sus textos en pruebas.

De la etapa 7 faltan las monedas.
