# Conectividad y transformación de datos en Power BI: RetailPro ETL

Preparación en Power Query del dataset `RetailPro_ETL_Dataset_.xlsx`, para que el equipo de análisis pueda construir el modelo de datos del proyecto RetailPro. El archivo trae 5 tablas con errores de calidad intencionales; el resultado son las mismas 5 tablas limpias, tipadas y relacionables.

## 1. Diagnóstico del archivo

El libro tiene 6 hojas: `DICCIONARIO` (documentación de campos, tipos esperados y si aceptan nulos) y 5 hojas de datos. Usé el diccionario como criterio para decidir qué hacer con cada nulo y con cada tipo.

| Tabla | Filas | Problemas encontrados |
|---|---|---|
| `territorios` | 8 | Sin problemas |
| `categorias` | 7 | Sin problemas |
| `clientes` | 244 | 4 filas duplicadas. `segmento` con variantes de mayúsculas (`minorista`, `CORPORATIVO`). `fecha_registro` como texto en dos formatos (`dd/mm/aaaa` y `aaaa-mm-dd`). Nulos en `email` (19), `ciudad` (12), `segmento` (8) y `fecha_registro` (4) |
| `productos` | 47 | 2 filas duplicadas. `activo` como texto (`Sí`, `SI`, `No`). `subcategoria` con variantes de mayúsculas (`notebooks`, `DISCOS EXTERNOS`, `networking`, `IMPRESORAS`). Nulos en `costo` (4) y `stock` (3) |
| `ventas` | 4.847 | 28 filas duplicadas. `fecha_venta` como texto en dos formatos (4.724 en `dd/mm/aaaa` y 95 en `aaaa-mm-dd`). `hora_venta` como texto en tres formatos (`15:08`, `22:31:49`, `11:57 AM`). `canal` con 9 escrituras para 3 canales. Nulos en `total_venta` (9), `canal` (37) y `hora_venta` (29) |

Los conteos de nulos y de formatos de `clientes`, `productos` y `ventas` son sobre las filas únicas, es decir, después de quitar los duplicados. Todas las claves primarias repetidas eran filas idénticas: no hay dos registros distintos con el mismo ID.

## 2. Carga del archivo

Usé el conector **Excel (Libro de Excel)**: *Obtener datos > Excel*, elegí el archivo y en el navegador marqué las 5 hojas de datos (`territorios`, `categorias`, `clientes`, `productos`, `ventas`). No cargué `DICCIONARIO`: es documentación, no datos para analizar. Revisé la vista previa de cada hoja antes de confirmar y usé **Transformar datos** para abrir el Editor de Power Query.

 )

Para que la ruta del archivo se cambie en un solo lugar, la guardé como parámetro (`ruta_archivo`) y las 5 consultas leen de él. El código M de cada consulta está en [`powerquery/`](powerquery/).

## 3. Transformaciones, en orden

Las 5 consultas empiezan igual (Origen, Hoja, Encabezados promovidos, Filas en blanco quitadas, Duplicados quitados) y después se diferencian. Los nombres de los pasos en Power BI son los del código M (por ejemplo, `FilasEnBlancoQuitadas`). El orden importa: **primero se quitan filas vacías y duplicados, y después se normaliza el contenido**, para no limpiar filas que se van a eliminar de todos modos.

### 3.1 `territorios` y `categorias`

| # | Paso aplicado | Qué hace | Por qué |
|---|---|---|---|
| 1-2 | Origen y Hoja | Lee el libro y navega hasta la hoja | Punto de partida |
| 3 | Encabezados promovidos | La primera fila pasa a ser nombre de columna | Sin esto las columnas se llaman `Column1`, `Column2`... |
| 4 | Filas en blanco quitadas | Control de filas totalmente vacías | No había ninguna, pero el paso protege la consulta si el archivo cambia |
| 5 | Duplicados quitados | Control de filas idénticas | No había ninguna |
| 6 | Tipo cambiado | Asigna el tipo de cada columna | Ver sección 4 |

 
 

### 3.2 `clientes`

| # | Paso aplicado | Qué hace | Por qué |
|---|---|---|---|
| 1-5 | Origen, Hoja, Encabezados promovidos, Filas en blanco quitadas, Duplicados quitados | Igual que arriba. Elimina 4 filas duplicadas (244 pasan a 240) | Un cliente cargado dos veces duplicaría sus datos en cualquier conteo de clientes |
| 6 | Columnas renombradas | `nombre` pasa a `nombre_cliente` | Distingue el nombre del cliente del nombre del producto al cruzar tablas |
| 7 | Valor reemplazado en `segmento` | `minorista` pasa a `Minorista` y `CORPORATIVO` a `Corporativo` | Sin esto, un gráfico por segmento mostraría 5 categorías en lugar de 3 |
| 8 | Fecha de registro como fecha | Convierte el texto en fecha, probando primero `aaaa-mm-dd` y si falla `dd/MM/yyyy` con cultura `es-AR` | Ver sección 4.1 |
| 9-11 | Valor reemplazado en `email`, `ciudad` y `segmento` | Los nulos pasan a `No informado`, `No informada` y `Sin segmento` | Ver sección 5 |
| 12 | Tipo cambiado | Asigna el tipo final a cada columna | Ver sección 4 |

 
### 3.3 `productos`

| # | Paso aplicado | Qué hace | Por qué |
|---|---|---|---|
| 1-5 | Origen, Hoja, Encabezados promovidos, Filas en blanco quitadas, Duplicados quitados | Igual que arriba. Elimina 2 duplicados (47 pasan a 45) | Los productos 8 y 27 estaban cargados dos veces |
| 6 | Columnas renombradas | `precio` pasa a `precio_lista` y `activo` a `producto_activo` | `precio` se confunde con `precio_unitario` de ventas, y `activo` es ambiguo cuando se cruza con clientes |
| 7 | Valor reemplazado en `subcategoria` | Unifica las 4 variantes de mayúsculas (`notebooks` pasa a `Notebooks`, etc.) | 19 escrituras quedan en 15 subcategorías reales |
| 8 | Valor transformado en `producto_activo` | `Sí` y `SI` pasan a verdadero; `No` pasa a falso | Es un dato de dos valores: un campo lógico es más claro y más liviano que un texto, y el diccionario lo define como lógico |
| 9 | Tipo cambiado | Asigna el tipo final a cada columna | Ver sección 4 |

 
### 3.4 `ventas`

| # | Paso aplicado | Qué hace | Por qué |
|---|---|---|---|
| 1-5 | Origen, Hoja, Encabezados promovidos, Filas en blanco quitadas, Duplicados quitados | Igual que arriba. Elimina 28 duplicados (4.847 pasan a 4.819) | Cada venta duplicada contaría su ingreso dos veces |
| 6 | Columnas renombradas | `canal` pasa a `canal_venta` y `descuento` a `descuento_pct` | `descuento_pct` aclara que es una tasa (0,05 = 5 %) y no un monto |
| 7 | Valor transformado en `canal_venta` | Recorta espacios y aplica mayúscula inicial: `ONLINE`, `online` y `Online` pasan a `Online` | Reduce 9 escrituras a 3 canales |
| 8 | Valor reemplazado en `canal_venta` | Los 37 nulos pasan a `No informado` | Ver sección 5 |
| 9 | Fecha de venta como fecha | Convierte el texto en `Date`, probando primero `aaaa-mm-dd` y si falla `dd/MM/yyyy` con `es-AR` | Ver sección 4.1 |
| 10 | Hora de venta como hora | Convierte los 3 formatos de texto en `Time` | Permite analizar ventas por franja horaria |
| 11 | Total completado | Recalcula `total_venta` cuando está vacío | Ver sección 5 |
| 12 | Columnas reordenadas | Deja el orden original de las columnas | La columna recalculada se agrega al final |
| 13 | Tipo cambiado | Asigna el tipo final a cada columna | Ver sección 4 |

 
## 4. Nombres y tipos de datos

Los nombres del archivo ya eran descriptivos y estaban en `snake_case`, no hacía falta traducir códigos técnicos. Solo renombré 5 columnas que se vuelven ambiguas al cruzar tablas (`nombre_cliente`, `precio_lista`, `producto_activo`, `canal_venta`, `descuento_pct`). Si preferís mantener los nombres del modelo SQL de M3, basta con eliminar esos pasos y ajustar los tipos.

| Tabla | Columna | Tipo | Por qué ese tipo |
|---|---|---|---|
| todas | `id_*` | Número entero | El diccionario los define como enteros y son las claves de las relaciones. Hay que tener los dos extremos de cada relación con el mismo tipo. En Power BI conviene marcarlos como *No resumir*, porque sumar IDs no tiene sentido |
| `clientes` | `nombre_cliente`, `email`, `ciudad`, `segmento` | Texto | Texto |
| `clientes` | `fecha_registro` | Fecha | Permite calcular antigüedad del cliente y filtrar por período |
| `productos` | `nombre_producto`, `subcategoria` | Texto | Texto |
| `productos` | `precio_lista`, `costo` | Moneda (decimal fijo) | Importes en dinero: 4 decimales fijos evitan errores de redondeo al sumar |
| `productos` | `stock` | Número entero | Unidades: no hay fracciones |
| `productos` | `producto_activo` | Verdadero/Falso | Solo tiene dos valores |
| `ventas` | `fecha_venta` | Fecha | Permite filtros temporales y diferencias entre fechas |
| `ventas` | `hora_venta` | Hora | Permite analizar ventas por franja horaria |
| `ventas` | `cantidad` | Número entero | Unidades: no hay fracciones |
| `ventas` | `precio_unitario`, `total_venta` | Moneda (decimal fijo) | Importes en dinero |
| `ventas` | `descuento_pct` | Porcentaje | Valores 0, 0,05 y 0,08 que se muestran como 0 %, 5 % y 8 % |
| `ventas` | `canal_venta` | Texto | Categoría |

### 4.1 Por qué las fechas necesitan cuidado

Las fechas llegan como **texto** y en dos formatos. Si quedan así no se pueden filtrar por año o mes. Pero convertirlas con la configuración regional equivocada es peor: `04/01/2025` significa 4 de enero en Argentina y 1 de abril en Estados Unidos. En `ventas`, 1.920 de las 4.724 fechas con barras tienen el día menor o igual a 12, es decir, son ambiguas y se leerían mal sin avisar. Por eso indiqué el formato `dd/MM/yyyy` y la cultura `es-AR` de forma explícita. El formato `aaaa-mm-dd` no es ambiguo y se prueba primero: si la conversión falla, se aplica el otro formato.

## 5. Valores nulos y duplicados

**Criterio general.** El diccionario indica qué campos aceptan nulos. Para los campos obligatorios no había nulos. Para los opcionales decidí según si el valor se puede **derivar**, si se puede **reemplazar sin inventar información**, o si conviene **dejarlo nulo**.

| Tabla | Columna | Nulos | Decisión | Justificación |
|---|---|---|---|---|
| `ventas` | `total_venta` | 9 | Se recalcula con `cantidad × precio_unitario × (1 − descuento)` | En las 4.810 filas con total informado la fórmula da el mismo valor al centavo, así que el dato se puede derivar sin supuestos. Dejarlo vacío subestimaba la facturación en $3.022,80 |
| `ventas` | `canal_venta` | 37 | `No informado` | El canal no se puede deducir de otras columnas. Con un valor por defecto la venta se conserva, y los gráficos por canal muestran explícitamente cuánto ingreso no tiene canal ($10.502,75) |
| `ventas` | `hora_venta` | 29 | Se deja nulo | La hora no es obligatoria. Reemplazarla por `00:00` inventaría una hora y distorsionaría el análisis por franja |
| `clientes` | `email` | 19 | `No informado` | Dato de contacto opcional: no se puede inventar y eliminar al cliente haría perder sus ventas |
| `clientes` | `ciudad` | 12 | `No informada` | Mismo criterio |
| `clientes` | `segmento` | 8 | `Sin segmento` | Mismo criterio. Esos 8 clientes tienen 140 ventas, que de otro modo quedarían fuera de cualquier análisis por segmento |
| `clientes` | `fecha_registro` | 4 | Se deja nulo | Una fecha por defecto (por ejemplo, hoy o la mínima) falsearía la antigüedad del cliente |
| `productos` | `costo` | 4 | Se deja nulo | No se puede derivar. Imputar un promedio inventaría un costo y falsearía el margen. Las 333 ventas de esos productos ($58.449,20, el 2,8 % del total) deben tratarse con cuidado al calcular márgenes |
| `productos` | `stock` | 3 | Se deja nulo | Stock desconocido no es lo mismo que stock cero: poner 0 diría que el producto está agotado |

**Duplicados (34 en total).** Eliminé filas **idénticas en todas las columnas**: 4 en `clientes`, 2 en `productos` y 28 en `ventas`. Antes de quitarlas verifiqué que cada ID repetido correspondía a filas idénticas, de modo que da lo mismo cuál se conserva y no se pierde información. Después de quitarlas, las claves primarias son únicas en las 5 tablas.

**Filas vacías.** No había ninguna, pero dejé el paso en las 5 consultas como control.

## 6. Criterio de estructura: separación de cliente y transacción

El archivo ya llega separado en tablas, así que acá el trabajo no fue dividir una tabla única, sino **verificar que la separación sea correcta**. El criterio es por dependencia: un dato pertenece a `clientes` si lo determina el cliente y no cambia entre compras, y a `ventas` si cambia con cada operación.

- **`ventas` (hechos):** contiene solo datos de la transacción (`fecha_venta`, `hora_venta`, `cantidad`, `precio_unitario`, `descuento_pct`, `total_venta`, `canal_venta`) y las claves `id_cliente` e `id_producto`. No tiene ningún dato descriptivo del cliente ni del producto.
- **`clientes`, `productos`, `categorias`, `territorios` (dimensiones):** cada una describe una sola entidad, con su clave primaria. `clientes` apunta a `territorios`, y `productos` apunta a `categorias`.

Comprobé la **integridad referencial**: ninguna venta apunta a un cliente o producto inexistente, ningún cliente a un territorio inexistente y ningún producto a una categoría inexistente (0 huérfanos en las 4 relaciones). Las relaciones del modelo son:

```
territorios (1) ── (N) clientes (1) ── (N) ventas (N) ── (1) productos (N) ── (1) categorias
```

Esta separación evita repetir datos: si un cliente cambia de segmento se corrige en una fila de `clientes` y no en cientos de ventas, que es lo mismo que busca la 3NF del Módulo 2.

## 7. Resultado final

| Tabla | Filas | Columnas | Control |
|---|---|---|---|
| `territorios` | 8 | 4 | Sin nulos |
| `categorias` | 7 | 3 | Sin nulos |
| `clientes` | 240 | 7 | `id_cliente` único. Único nulo: `fecha_registro` (4) |
| `productos` | 45 | 8 | `id_producto` único. Nulos: `costo` (4) y `stock` (3) |
| `ventas` | 4.819 | 10 | `id_venta` único. Único nulo: `hora_venta` (29). Facturación total: $2.124.587,94. Fechas del 2025-01-01 al 2026-09-30 |

En la carpeta [`referencia/`](referencia/) están las 5 tablas resultantes en CSV, para comparar con lo que se ve en Power BI.

## 8. Observaciones

- **15 clientes no tienen ventas** y **3 productos tampoco** (Webcam 4K Pro, Soporte Notebook Pro e Impresora 3D Compact). No son un error de datos, pero son los casos que se pueden detectar con `LEFT JOIN` en el Módulo 5.
- **Hay ventas de productos sin costo** (333 ventas). Al crear la medida de margen conviene decidir cómo se tratan.
- **Las fechas de venta van de enero de 2025 a septiembre de 2026**, mientras que los registros de clientes llegan hasta diciembre de 2024: ninguna venta es anterior al alta del cliente.

## Estructura del repositorio

```
├── README.md
├── capturas/            capturas de "Pasos aplicados"
├── powerquery/          parámetro y código M de las 5 consultas
└── referencia/          tablas resultantes en CSV
```


