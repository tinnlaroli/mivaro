# Documentación técnica de MiVaro

Describe cómo está hecha la app hoy. Lo que todavía no se construye aparece marcado como **propuesto** o **Falta**.

| Documento | Responde | Para quién |
|---|---|---|
| [1. Requerimientos](1-requerimientos.md) | Qué debe hacer, con qué calidad y cómo se acepta | Producto, pruebas |
| [2. Casos de uso](2-casos-de-uso.md) | Cómo se usa, paso a paso, y qué pasa cuando algo falla | Producto, diseño, pruebas |
| [3. Arquitectura](3-arquitectura.md) | Cómo se divide, por qué y con qué riesgos | Desarrollo |
| [4. Base de datos](4-base-de-datos.md) | Modelo entidad-relación, reglas y migraciones | Desarrollo |
| [5. Diccionario de datos](5-diccionario-de-datos.md) | Cada tabla y columna: tipo, llaves y significado | Desarrollo |
| [6. Diagramas](6-diagramas.md) | Clases, secuencia, estados, actividad, despliegue y navegación | Desarrollo |
| [7. Interfaces](7-interfaces.md) | Puente entre Flutter y Kotlin, hoja de Google, precios y GitHub | Desarrollo, integración |
| [8. Pruebas y trazabilidad](8-pruebas.md) | Qué se prueba, qué no, y qué prueba cubre cada requerimiento | Pruebas, desarrollo |
| [9. Seguridad](9-seguridad.md) | Qué se protege, qué se revisó con OWASP y qué queda | Desarrollo, seguridad |

GitHub dibuja los diagramas al abrir cada documento. Para verlos juntos y sin internet, descarga [diagramas.html](diagramas.html).

**También:** [estado actual](../estado-actual.md), [etapas](../etapas.md), [pantallas](../pantallas.md), [sistema visual](../../DESIGN.md), [cómo publicar una versión](../publicar.md), [privacidad](../../PRIVACY.md) y [seguridad](../../SECURITY.md).

## Por dónde empezar

- **Quiero agregar un banco:** [guía](../../CONTRIBUTING.md#agregar-un-banco) y [actividad: detección](6-diagramas.md#actividad-detección).
- **Quiero cambiar una pantalla:** [capas](3-arquitectura.md#capas) y [el puente](7-interfaces.md#puente-entre-flutter-y-kotlin).
- **Quiero cambiar una tabla:** [migraciones](4-base-de-datos.md#migraciones) y [comprobación](4-base-de-datos.md#comprobación).

## Convenciones

- Identificadores: **RF** requerimiento funcional, **RNF** no funcional, **CU** caso de uso, **D** decisión. No se reutilizan aunque algo se quite.
- El código, las tablas y los documentos usan español, con las mismas palabras.
- Los montos y nombres de los ejemplos son inventados.

## Glosario

| Palabra | Significado |
|---|---|
| Movimiento | Un ingreso o un egreso. Es lo único que cambia lo que queda, junto con comprar o vender inversiones |
| Egreso | Un gasto. En la base y en algunos nombres del código aparece como `gasto` |
| Pase | Dinero que cambia de tarjeta sin entrar ni salir |
| Tarjeta o cuenta | Lugar donde está el dinero: débito, crédito, ahorro o efectivo |
| Sin asignar | Dinero que existe, pero no se ha dicho en qué tarjeta está. En la app: "Faltan por repartir" |
| Aviso | Notificación de un banco guardada para decidir qué hacer con ella |
| Lector | Clase que entiende el texto de un aviso |
| Duda | Advertencia que se muestra antes de registrar un aviso |
| Rubro | Una categoría o un grupo |
| Activo | Algo en lo que se invierte o que se sigue: acción, fondo, índice o cripto |
| Entrada | Inversión que ya se tenía: suma cantidad sin sacar dinero de una tarjeta |
| Hoja | La hoja de cálculo de Google de cada persona, opcional |
| Extra | Lo que se copia a la hoja y no es un movimiento: tarjetas, pases, límites, rubros e inversiones |

## Mantenerla al día

```powershell
python docs/tecnica/generar.py
```

Vuelve a escribir el diccionario a partir del esquema y revisa que los enlaces, los requerimientos, las pruebas y las acciones del puente citados existan. GitHub corre la misma revisión en cada cambio. Si tocas un diagrama, agrega `--dibujar` para rehacer `diagramas.html`; necesita Google Chrome e internet.
