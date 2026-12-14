# Fuente de los datos (1.3)

Se usó dato real siempre que fue posible. Lo que ninguna fuente publica (compras internas, lotes y tickets de venta de una
farmacia) se generó, y más abajo se explica por qué.

## Fuentes usadas

### 1. COFEPRIS: Listado de medicamentos de referencia 2025/02

- **Qué es:** tabla oficial de 1,419 medicamentos de referencia con fármaco, forma farmacéutica, concentración, fracción (régimen de venta), denominación distintiva, registro sanitario y titular.
- **Cita (APA 7):** Comisión Federal para la Protección contra Riesgos Sanitarios. (2025, 15 de diciembre). *Listado actualizado de medicamentos de referencia 2025/02* [Archivo PDF]. Secretaría de Salud. https://www.gob.mx/cms/uploads/attachment/file/1059456/LMR_2025-02_Diciembre_2025R.pdf
- **Formato original:** PDF con una tabla. Se extrajo con `pdfplumber` a `datos/crudo/cofepris_lmr_2025_02.csv` (1,419 filas, sin números faltantes ni repetidos en la secuencia).
- **Licencia:** el documento no declara licencia explícita. Se usa con fines académicos y con cita.
- **Fecha de consulta:** [PENDIENTE: escribe el día que lo descargaste].

### 2. PROFECO: Quién es quién en los precios

- **Qué es:** precios levantados por PROFECO en comercios, con producto, presentación, marca, cadena, sucursal, municipio y fecha.
- **Cita (APA 7):** Procuraduría Federal del Consumidor. (2026). *Quién es quién en los precios* [Conjunto de datos]. https://datos.profeco.gob.mx/index.php#tab-quien-precios
- **Formato original:** Excel. Se filtró `catalogo = Medicamentos` (sin artículos de cuidado personal), solo Ciudad de México: 17,957 precios, del 16 al 30 de octubre de 2026, 19 cadenas y 12 municipios. Quedó en `datos/crudo/profeco_medicamentos_cdmx_oct2026.csv`.
- **Licencia:** [PENDIENTE: copia aquí el texto de los términos de uso de datos.profeco.gob.mx. Si no dice nada, escribe «no declara licencia explícita»].
- **Fecha de consulta:** [PENDIENTE: día de descarga].

### 3. Consejo de Salubridad General: Cuadro Básico y Catálogo de Medicamentos (solo para categorías)

- **Cita (APA 7):** Consejo de Salubridad General. (2017). *Cuadro básico y catálogo de medicamentos* [Archivo PDF]. Organización Mundial de la Salud. https://cdn.who.int/media/docs/default-source/essential-medicines/national-essential-medicines-lists-(neml)/paho_neml/mexico_neml_2017.pdf?sfvrsn=ea559c97_1 [PENDIENTE: confirma año y título en la portada del PDF]
- **Uso:** solo el índice, para saber a qué grupo terapéutico (22 grupos) pertenece cada principio activo (969 principios activos). El PDF **no** se sube al repositorio porque tiene derechos reservados del Consejo; `datos/crudo/grupos_terapeuticos.csv` solo guarda «principio activo → grupo».

### 4. Ley General de Salud, artículo 226

- Define qué fracciones exigen receta: I a IV con receta; V y VI de venta sin receta. Es la regla con la que se llenó `medicamento.requierereceta`.
- **Consulta:** Congreso de la Unión. (s. f.). *Ley General de Salud*, art. 226. https://mley.mx/LGS/articulo/226/ (portal que reproduce el texto de la Cámara de Diputados; el propio portal avisa que no confirma la vigencia jurídica).

## Cómo se relacionan los datos con el esquema

| Tabla | Filas | De dónde sale | Qué es real y qué no |
|---|---|---|---|
| `categoria` | 20 | 18 grupos del Cuadro Básico + «Medicamento sin grupo terapéutico» + «Material de curación y otros» | Los 18 grupos son reales; las otras dos son etiquetas nuestras. |
| `fabricante` | 61 | Titular del registro de COFEPRIS; si no hay registro, la marca de PROFECO; si tampoco, «FABRICANTE NO IDENTIFICADO» | Real, salvo la etiqueta de «no identificado». Correo, web, teléfono, país y código postal quedan vacíos: ninguna fuente los trae. |
| `producto` | 490 | PROFECO: cada combinación distinta de producto, presentación y marca | Nombre, presentación y precio (mediana de los precios de PROFECO) son reales. `contenido` solo se llena en 200 productos que cruzan por marca con COFEPRIS. |
| `medicamento` | 445 | Productos con cruce con COFEPRIS, con un grupo del Cuadro Básico o con forma farmacéutica | Principio activo real en 264; en 181 no se conoce y se guarda el nombre comercial. `requierereceta` es real solo donde hubo cruce. |
| `otro_producto` | 45 | Productos sin cruce y sin forma farmacéutica (alcohol, gasas, vendas, suplementos…) | Real; el tipo se asignó con palabras clave. |
| `compra`, `detalle_compra` | 300 y 1,183 | **Generadas** | Los productos y precios base son reales; fechas, cantidades y descuentos son simulados. |
| `lote` | 1,055 | **Generada** | Igual que arriba. |
| `venta`, `detalle_venta` | 1,000 y 2,311 | **Generadas** | Productos y precios reales; fechas (16 a 30 de octubre de 2026), pagos y cantidades simulados. |

**Porcentaje:** 1,061 filas son de datos reales (15 %) y 5,849 son generadas (85 %). Lo generado son las tablas de operaciones, y todas
las tablas generadas tienen más de 200 filas.

## Por qué se generaron compras, lotes y ventas

Ni COFEPRIS ni PROFECO publican lo que ocurre dentro de una farmacia: qué compró, de qué lote ni qué vendió cada día. Esa información
es privada de cada negocio. Se generó con `poblar/generar_sintetico.py` con una semilla fija (resultado repetible) y reglas que cuidan
la coherencia: el precio de compra es entre 60 % y 80 % del precio de venta, el total siempre cuadra con sus líneas, la caducidad es
2 a 3 años después de la fabricación y las medicinas llevan IVA de 0 % y el resto de 16 %. Limitación: las ventas no descuentan el
inventario de los lotes.

## Fuentes revisadas y descartadas

| Fuente | Por qué no se usó |
|---|---|
| Precios máximos de patente (Secretaría de Economía, marzo 2022) | Precios de 2022; solo 41 de los 1,419 registros coinciden por marca. |
| Licitaciones de medicamentos de Birmex / IMSS Bienestar | Compras de hospitales al mayoreo (por ejemplo 192,264 piezas), descripciones genéricas del Cuadro Básico y RFC de personas físicas que no deben guardarse. |
| Compras del INPER (datos abiertos) | Compras hospitalarias que no se pueden ligar con el listado de COFEPRIS. |
| Conjunto de Zenodo con ~3,000 medicamentos y precios | No se pudo comprobar su procedencia ni su licencia. |
| API de Compara Medicamentos | Solo se contó con un resumen de su documentación hecho por un tercero, sin confirmar condiciones de uso. |

## Qué venía mal en los datos

| Problema | Qué se hizo |
|---|---|
| La fracción salía como `I V` o `V I` en 46 filas (salto de línea en el PDF) | Se quitaron los espacios: `IV`, `VI`. |
| 94 % de las marcas de PROFECO son `S/M` (sin marca) | Se usa el nombre del producto para cruzar con COFEPRIS y el fabricante queda «no identificado» si no hay cruce. |
| Presentaciones de hasta 133 caracteres y concentraciones de hasta 152 | Se ampliaron las columnas (migración 001). Antes de migrar se rechazaban 26 productos. |
| Varios registros de COFEPRIS para una misma marca | Se elige el registro cuya concentración comparte más números con la presentación; si hay empate, el de menor número. |
| Mismos productos repetidos en muchas sucursales y fechas | Una fila por combinación y precio mediano. |
| Cruce por principio activo ambiguo | No se copia fabricante ni concentración (solo el principio activo y la fracción más común), para no atribuir un titular equivocado. |
| 216 filas del almacén de agua sin colonia ni alcaldía | Se describen en `proyecto-asignado/carga-agua.md`. |

## Cómo se reproduce

```bash
python3 -I poblar/crear_grupos.py <cuadro_basico.txt> datos/crudo/grupos_terapeuticos.csv   # solo si se tiene el PDF
python3 -I poblar/preparar_datos.py datos      # cruza COFEPRIS y PROFECO y escribe datos/limpio/*.csv
python3 -I poblar/generar_sintetico.py datos   # compras, lotes y ventas
./poblar/cargar.sh                              # carga en la base (ver README.md)
```
