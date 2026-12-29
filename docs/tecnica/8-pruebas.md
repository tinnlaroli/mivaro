# 8. Pruebas y trazabilidad

## Niveles

| Nivel | Qué cubre | Dónde | Cómo se corre |
|---|---|---|---|
| Núcleo | Detección, base, migraciones, sincronización, respaldos, cifrado, metas, pagos fijos, Excel, inversiones y precios | `android/app/src/test` | `./gradlew :app:testDebugUnitTest`, en `android/` |
| Pantallas | Formularios, gestos, navegación, accesibilidad y mensajes | `test/` | `flutter test` |
| Esquema | Restricciones y migración 1 a 2, con SQL directo | `docs/probar_esquema.py` | `python docs/probar_esquema.py` |
| Hoja | El script contra una hoja simulada | `apps-script/prueba.js` | `node apps-script/prueba.js` |
| Documentos | Diccionario, enlaces, requerimientos, pruebas y puente | `docs/tecnica/generar.py` | `python docs/tecnica/generar.py --revisar` |
| Manual | Lo que depende de Android, un banco o un servicio real | Un teléfono | [Lista](#manual) |

- Las pruebas del núcleo usan SQLite real en memoria, no simulado. La hoja y las fuentes de precios sí se simulan.
- En cada cambio, GitHub corre todo menos lo manual. También busca claves, correos y emojis, comprueba que Gradle sea el oficial y compila la app.
- Los datos de las pruebas son inventados.

## Trazabilidad

Solo requerimientos con algo construido. "Manual" quiere decir que no hay una prueba automática que lo cubra.

| Requerimiento | Código principal | Pruebas |
|---|---|---|
| RF-01 | `anotar.dart`, `Movimientos.kt` | `anotar un gasto con monto y categoría`, `guardarEditarYBorrar` |
| RF-02 | `anotar.dart`, `Movimientos.kt` | `guardarEditarYBorrar` |
| RF-03 | `deslizar.dart`, `Movimientos.kt` | `a la derecha elimina, pero antes pregunta`, `a la izquierda edita, y eliminar desde ahí también pregunta`, `deshacerIgnorarYBorrar` |
| RF-04 | `Mosaico.kt` | Manual |
| RF-06 | `Cuentas.kt` | `repartirNoCambiaElTotal`, `gastarConUnaTarjeta` |
| RF-07 | `Cuentas.kt`, `tarjetas.dart` | `pasar dinero y deshacerlo`, `repartirNoCambiaElTotal` |
| RF-08 | `Cuentas.kt`, `Esquema.kt` | `quitarUnaTarjetaConservaLoDemas`, `tarjetasConDatosInvalidos`, `unaInstalacionNuevaEmpiezaConEfectivo` |
| RF-09 | `Cuentas.kt` | `repartirNoCambiaElTotal` |
| RF-10 | `Escucha.kt`, `Textos.kt`, `LectorGeneral.kt` | `compraConTarjeta`, `envioSpei`, `ingresos`, `retiroDeCajero`, `mercadoPago`, `paypal`, `losAvisosJuntosSeLeenUnoPorUno`, `ignoraAnunciosYRechazos` |
| RF-11 | `Avisar.kt`, `Respuesta` | `registrarUnaSolaVez`, `aprobar un movimiento detectado`; la notificación, manual |
| RF-12 | `Avisos.kt` | `elBancoRecuerdaSuTarjeta` |
| RF-14 | `Dudas.kt`, `Avisos.kt` | `repetidoDeAlgoYaAnotado`, `mismaNotificacionNoSeRepite` |
| RF-15 | `Avisos.kt` | `deshacerIgnorarYBorrar` |
| RF-16 | `Avisos.kt` | `loNoEntendidoSeMuestraYSePuedeAnotar` |
| RF-17 | `Avisos.kt` | `recuerdaLaCorreccion` |
| RF-18 | `Movimientos.kt`, `inicio.dart` | `repartirNoCambiaElTotal`, `invertir baja lo que queda sin contar como egreso` |
| RF-19 | `mes.dart` | `cuentas del mes y saldo por día` |
| RF-20 | `movimientos.dart` | `buscar sin acentos y por monto` |
| RF-21 | `categoria.dart`, `Catalogos.kt` | `poner un límite desde el mes`, `limitePorCategoria` |
| RF-22 | `Fijos.kt`, `fijos.dart`, `Recordar.kt` | `lasFechasDeUnFijo`, `registrarSaltarYDeshacerUnFijo`, `agregar un pago fijo`, `un ingreso fijo trae su categoría aunque se haya renombrado, y atrás regresa a elegir`, `Inicio dice lo que queda de verdad y registra con un toque`; el recordatorio, manual |
| RF-23 | `Copia.kt`, `Cifrado.kt`, `respaldo.dart` | `elRespaldoLlevaCadaTabla`, `laContrasenaVaCompletaYConAcentos`, `csvParaExcel`, `pide la contraseña dos veces` |
| RF-24 | `candado.dart`, `Candado.kt` | `no deja ver nada hasta que Android confirma`, `perdona un minuto y conserva lo que estaba abierto`, `se pone en Ajustes, y sin huella no cambia`; la huella real, manual |
| RF-25 | `piezas.dart`, `Ajustes.kt` | `elegir tema, ocultar montos y deshacer` |
| RF-26 | `Libro.kt`, `Sincronizar.kt`, `Codigo.gs` | `subirYBajar`, `contratoConLaHoja`, `elEnvioEnCursoNoSeCorta`, `ningunaPeticionSePierde`, `loQueCambiaDuranteElEnvioSeVuelveASubir`, `losMovimientosSubenEnTandasYUnErrorNoLasDetiene` |
| RF-27 | `Codigo.gs` | `apps-script/prueba.js` |
| RF-28 | `Movimientos.kt` | `elErrorQuedaEnSuMovimiento` |
| RF-29 | `catalogos.dart`, `Catalogos.kt` | `crear una`, `desde Anotar se crea y queda elegida`, `categoriaNuevaQuedaDisponible` |
| RF-30 | `catalogos.dart`, `Catalogos.kt` | `renombrarUnaCategoriaConservaTodo`, `gruposSeRenombranYSeBorran`, `siempreQuedaUnaCategoria`, `ordenarSoloSubeLoQueSeMovioYLlegaAOtroTelefono`, `acomodar arrastrando` |
| RF-31 | `Catalogos.kt` | `borrarUnaCategoriaPasaSusMovimientos`, `eliminar una con movimientos pregunta a dónde pasan` |
| RF-32 | `Catalogos.kt`, `Respaldo.kt` | `filasDanadasOEscritasAManoNoRompenNada` |
| RF-33 | `Cuentas.kt`, `tarjetas.dart` | `crear una de crédito guarda la deuda en negativo` |
| RF-34 | `cuadrar.dart`, `Cuentas.kt` | `cuadrarDiceLaDiferenciaSinCambiarNada`, `loQueQuedaPorAclararNoTocaElTotalYSeVaAlAclararlo`, `losCuadresPasanDeUnTelefonoAOtro`, `anotar la compra que faltaba hace que cuadre solo` |
| RF-40 | `Metas.kt`, `metas.dart` | `unaMetaNecesitaNombreYPuedeNoTenerTope`, `crear una meta, apartar y deshacer`, `cumplirUnaMetaSueltaSuDinero` |
| RF-41 | `Metas.kt` | `apartarNoMueveElDinero`, `metasYFijosPasanDeUnTelefonoAOtro` |
| RF-42 | `metas.dart` | `avisa si se gastó lo apartado` |
| RF-43 | `Inversiones.kt` | `una acción lleva precio a mano y su compra se borra y se deshace`, `laEscritaAManoSeConecta` |
| RF-44 | `Inversiones.kt`, `inversiones.dart` | `comprarSacaDineroPeroNoEsGasto`, `comprar cripto con una tarjeta`, `datosInvalidosNoEntran` |
| RF-45 | `Inversiones.kt` | `loQueYaTeniasNoMueveDinero` |
| RF-46 | `Posicion.kt` | `costoPromedioYGananciaRealizada`, `valorDeCadaDia` |
| RF-47 | `precios/`, `MainActivity.kt` | `actualizarTraeElPrecioYLaHistoriaQueFalta`, `dataBursatil`, `horarioDeLaBolsa`, `soloSePideLoQueFalta`; con servicios reales, manual |
| RF-48 | `Inversiones.kt` | `una acción lleva precio a mano y su compra se borra y se deshace` |
| RF-50 | `Respaldo.kt` | `unTelefonoNuevoRecuperaTodo`, `losCambiosPasanDeUnTelefonoAOtro`, `lasInversionesPasanDeUnTelefonoAOtro`, `siLaPestanaAppSePierdeElTelefonoLaVuelveALlenar`, `respaldarYRecuperarEnOtroTelefono`, `unRespaldoMaloNoCambiaNada`, `recuperar pregunta antes de borrar lo que hay` |
| RF-52 | `ajustes.dart` | `en Inicio va aparte, y si se apagan no aparecen` |
| RF-54 | `inversiones.dart`, `CatalogoBolsa.kt` | `ver el precio, seguir y dejar de seguir`, `las opciones salen mientras se escribe`, `seguirSinComprar`, `unIndiceSeSiguePeroNoSeCompra` |
| RF-55 | `importar.dart`, `ArchivoExcel.kt` | `importaElEjemploUnaSolaVez`, `archivosQueNoSirven`, `conectarLaHojaNoRepiteLoImportado` |
| RF-56 | `actualizar.dart`, `Actualizar.kt` | `avisa de una versión nueva, la baja y dice si falló`, `compararVersiones`, `soloAceptaInstaladoresDeEsteRepo` |
| RF-57 | `tema.dart`, `ajustes.dart` | `elegir tema, ocultar montos y deshacer` |
| RF-58 | `Escucha.kt`, `inicio.dart` | `dice si Android dejó de pasar los avisos del banco`; la reconexión, manual |
| RF-59 | `disenos.dart`, `Respaldo.kt` | `losCambiosPasanDeUnTelefonoAOtro` |

## No funcionales

| Id | Cómo se comprueba | Estado |
|---|---|---|
| RNF-01 | Las pruebas del núcleo no usan red | Parcial: falta un recorrido en modo avión |
| RNF-02 | Medir en el Galaxy A35 con 10,000 movimientos | Falta medir |
| RNF-03 | Revisión del código: `Escucha` compara la app antes de leer | Revisado |
| RNF-04 | `elTextoSeOlvidaALos90Dias` | Probado |
| RNF-05 | `noSumaMonedasDistintas`, `repartirNoCambiaElTotal` y restricciones del esquema | Probado |
| RNF-06 | Una semana de uso con la batería de Android | Falta medir |
| RNF-07 | `con TalkBack están las mismas acciones`, `con "Quitar animaciones" todo cambia al instante`, `se puede usar en $nombre` | Parcial: falta un recorrido completo con TalkBack |
| RNF-08 | Esquema compatible con SQLite 3.18; uso en un Galaxy A35 | Parcial: no se ha probado en Android 8 |
| RNF-09 | `coinGeckoSoloRecibeLaClave`, `laClaveDeLaBolsaNoSaleEnLosErrores` | Probado |
| RNF-10 | Buscar textos dentro del código | No se cumple: los textos están en el código |
| RNF-11 | `.github/workflows/pruebas.yml` | Parcial: busca claves y correos, no números de cuenta |

## Migraciones y contratos

| Qué se protege | Pruebas |
|---|---|
| Actualizar sin perder datos | `migraLaVersion1`, `laVersion3SeparaElEmojiSinPerderNada`, `laVersion4SubeLoQueSoloEstabaEnElTelefono`, `desdeLaVersion5`, `laVersion8AceptaMetasYFijos` |
| Formato con las pantallas | `contratoConLasPantallas` |
| Formato con la hoja | `contratoConLaHoja`, `conUnScriptViejoNoSePierdeNadaYSeAvisa` |

## Manual

Antes de publicar una versión que toque cada parte:

| Prueba | Se acepta si | Última vez |
|---|---|---|
| Instalar encima de la versión anterior | Se conservan datos y conexión con la hoja | Hecha |
| Compra real con cada banco | Pregunta en menos de 5 segundos, con el monto correcto | Funciona con compras reales en un Galaxy A35; falta hacerlo con cada banco |
| Cerrar la app desde recientes y recibir un aviso | La lectura sigue conectada | Conexión comprobada; falta un aviso real |
| Corte real de la lectura | Inicio lo avisa y un toque la reconecta | Pendiente |
| Precio de una cripto y de una acción | Aparecen con fecha y gráfica | DataBursatil funciona en un Galaxy A35; falta la cripto |
| Botones de la notificación con el teléfono bloqueado | Piden desbloquear, y registran o ignoran una sola vez | Pendiente |
| Actualizar con la hoja y DataBursatil ya conectadas | Las dos siguen conectadas, sin volver a pegar nada | Pendiente |
| Pedir huella al abrir, al volver y con el PIN | Tapa la app y abre solo a su dueño | La huella funciona en un Galaxy A35; falta el PIN |
| Recordatorio de un pago fijo | Llega por la mañana y Registrar lo anota una vez | Pendiente |
| Guardar un respaldo y recuperarlo | El archivo abre y todo queda igual | Pendiente |
| Primeros pasos en una instalación limpia | Alguien ajeno llega a Inicio sin ayuda | Pendiente |
| Restaurar en otro teléfono real | Mismos saldos | Pendiente |

## Lo que todavía no se cubre

- No hay pruebas automáticas en un Android real: servicios, permisos y notificaciones se revisan a mano.
- La precisión de la detección (9 de 10 avisos) no se ha medido con avisos reales suficientes.
- No se mide el porcentaje de código cubierto.
