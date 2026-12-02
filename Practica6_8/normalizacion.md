# Farmacontrol · dependencias y normalización

## 1.1 Pautas informales

|Tabla|Cada fila es…|Nulos, anomalías y reunión|
|---|---|---|
|categoria|una categoría del catálogo|Descripción opcional.|
|fabricante|un fabricante|Contacto opcional: varios NULL posibles. Se admite un solo teléfono por campo. Para varios números se necesita una relación separada.|
|producto|un producto del catálogo con su clasificación y fabricante|Contenido opcional. No se repiten los nombres de fabricante y categoría.|
|medicamento|los atributos particulares de un medicamento|Concentración opcional. La receta corresponde al producto presentado.|
|otro_producto|los atributos particulares de otro artículo|Atributos obligatorios específicos de este subtipo.|
|compra|el encabezado de una compra|Montos registrados al cierre. Conciliar con líneas al modificar la compra.|
|detalle_compra|una línea por producto y compra|Precio histórico de la línea, no el precio actual del producto.|
|lote|un lote identificado dentro de su producto|Compra de origen opcional. Para unir con detalle_compra usar ambas columnas; unir solo por compra multiplica lotes.|
|venta|el encabezado de una venta|Montos registrados al cierre. Conciliar con líneas al modificar la venta.|
|detalle_venta|una línea por producto y venta|La clave compuesta impide repetir un artículo en la misma venta.|

Cada fila describe un solo hecho. Los encabezados pueden existir sin detalles. Las referencias por clave completa evitan combinaciones espurias. Para conservar referencias opcionales se requiere LEFT JOIN. La repetición de importes de cabecera puede causar anomalías de actualización entre tablas incluso cuando una relación cumple BCNF. En este análisis son importes contabilizados: el DDL no impone que total sea siempre subtotal − descuento + impuesto. Si el negocio establece esta igualdad exacta, aparece una DF adicional en compra y venta, y conviene calcular total al consultar o usar una columna generada.

## 1.2 y 1.3 F, cierres y formas normales

### Dictamen de las cuatro pautas por tabla (ejercicio 1.1)

|Tabla|Semántica de la fila|Anomalías que se evitan o que persisten|Nulos|Condición de reunión correcta|
|---|---|---|---|---|
|categoria|Una clasificación|El nombre se edita en un lugar y es único.|descripcion opcional, un atributo.|producto.categoria_id = categoria.id|
|fabricante|Un fabricante|El catálogo admite fabricantes antes de registrar productos. UN solo campo teléfono limita registrar varios; guardar una lista rompería la atomicidad asumida.|Cinco campos opcionales de contacto o ubicación: es la tabla más expuesta a muchos NULL.|producto.fabricante_id = fabricante.id; usar unión externa para conservar los que no tienen artículos.|
|producto|Una presentación comercial|La categoría y el fabricante se referencian por clave. Cambiar su nombre no requiere actualizar el catálogo de productos.|contenido opcional.|Por id al subtipo y las dos FK a sus catálogos.|
|medicamento|Información farmacológica de un producto|No se repiten nombre de producto ni precio. El DDL de los dos subtipos no obliga por sí solo a que su pertenencia sea exclusiva y total.|concentracion opcional.|producto_id = producto.id; la PK impide duplicar la fila base.|
|otro_producto|Información del subtipo complementario|La separación evita columnas farmacológicas sin significado. La exclusividad requiere control conjunto con medicamento.|Sin columnas opcionales.|producto_id = producto.id.|
|compra|Una operación de entrada|El total registrado puede quedar desfasado si se actualizan líneas sin conciliar el encabezado.|Sin columnas opcionales.|compra.id = detalle_compra.compra_id.|
|detalle_compra|Un artículo adquirido en una compra|Se registra el precio de la operación una sola vez para ese par.|Sin columnas opcionales.|Por compra_id y producto_id al relacionar con lote.|
|lote|Una recepción identificada dentro de un producto|Una actualización aislada de disponibles puede desfasar inventario y movimientos. El diseño registra la compra de origen opcionalmente.|compra_id admite NULL, por lo que puede perderse trazabilidad respecto a la regla conceptual.|Por producto_id y numerolote para identificar el lote; por compra_id y producto_id para recuperar su compra detallada.|
|venta|Una operación de salida|Conciliar sus importes con líneas evita que queden obsoletos.|Sin columnas opcionales.|venta.id = detalle_venta.venta_id.|
|detalle_venta|Un artículo en una venta|La PK compuesta evita dos precios diferentes para el mismo artículo en la misma venta. El precio histórico puede diferir del catálogo.|Sin columnas opcionales.|Por venta_id al encabezado y por producto_id al catálogo.|

Una reunión correcta puede producir varias líneas por documento de forma legítima. Una fila espuria mezcla hechos que nunca ocurrieron juntos: unir lote con detalle_compra sólo por compra_id asociaría cada lote con otros productos de la misma compra. La compra 1 de la carga permite observar esta diferencia.

Cada flecha de la tabla representa una DF por atributo del lado derecho. Atributos con el mismo nombre en relaciones distintas son diferentes. Se usan identificadores por entidad, un solo detalle por par documento/producto y numeración de lote local a cada producto. Un nombre de producto puede repetirse. El precio histórico depende de la operación. Un correo opcional con UNIQUE no es clave candidata de toda la tabla porque PostgreSQL admite varios NULL.

|Relación|Inicio K|Primer paso: atributos nuevos que determina K|Segundo paso, minimalidad y forma|
|---|---|---|---|
|categoria|id|nombre, descripcion, estado|K⁺ = toda la fila. ∅⁺ = ∅. BCNF.|
|fabricante|id|nombre, correo, sitioweb, telefono, pais, estado, codigopostal|K⁺ = toda la fila. ∅⁺ = ∅. BCNF.|
|producto|id|nombre, presentacion, contenido, precioventa, estado, categoria_id, fabricante_id|K⁺ = toda la fila. ∅⁺ = ∅. BCNF.|
|medicamento|producto_id|principioactivo, concentracion, requierereceta|K⁺ = toda la fila. ∅⁺ = ∅. BCNF.|
|otro_producto|producto_id|tipoproducto, unidadventa|K⁺ = toda la fila. ∅⁺ = ∅. BCNF.|
|compra|id|fecha, subtotal, descuento, impuesto, total, estado|K⁺ = toda la fila. ∅⁺ = ∅. BCNF.|
|detalle_compra|compra_id, producto_id|cantidad, preciounitario, descuento|K⁺ = toda la fila. Cada componente solo se cierra sobre sí mismo. BCNF.|
|lote|producto_id, numerolote|compra_id, fechafabricacion, fechacaducidad, cantidadrecibida, disponibles, estado|K⁺ = toda la fila. Cada componente solo se cierra sobre sí mismo. BCNF.|
|venta|id|fechahora, subtotal, descuento, impuesto, total, metodopago, estado|K⁺ = toda la fila. ∅⁺ = ∅. BCNF.|
|detalle_venta|venta_id, producto_id|cantidad, preciounitario, descuento|K⁺ = toda la fila. Cada componente solo se cierra sobre sí mismo. BCNF.|

En categoria, nombre es obligatorio y único por regla de catálogo. Añadir nombre → id. Cierre alternativo: {nombre} → {nombre,id} → todos los atributos. Para las otras tablas, las claves indicadas son las únicas bajo las reglas declaradas: sus componentes no se obtienen en ningún lado derecho no trivial. Las columnas FK por sí solas no implican DF sobre los demás atributos de la misma tabla. Cada determinante no trivial es una superclave, lo que demuestra también 1FN (valores atómicos), 2FN y 3FN.

**Cubierta mínima.** Partimos de las flechas agrupadas anteriores, de nombre → id en categoria y de sus consecuencias explícitas nombre → descripcion y nombre → estado. (1) Descomponer cada lado derecho en atributos individuales por descomposición y unión de Armstrong. (2) Ninguna clave simple tiene atributo sobrante porque el cierre del vacío es vacío. En cada detalle, al quitar producto_id queda solo el identificador del documento; al quitar el documento queda solo producto_id. En lote, los cierres de producto_id y numerolote por separado son los propios conjuntos. Ninguno obtiene el atributo dependiente. (3) Quitar nombre → descripcion: sin esa flecha, nombre → id → descripcion. Quitar nombre → estado: nombre → id → estado. Queda exactamente la tabla expandida y nombre → id. Si se retira K → a del resultado final, K⁺ pierde a: ninguna otra flecha introduce a en esa relación, salvo el ciclo id/nombre, que tampoco puede recuperar el extremo faltante de una de sus dos flechas. Por tanto no queda redundancia.

**Intercambio real pendiente.** Registrar equipo, fecha y conjunto G textual. Para cada X → Y de G calcular X⁺ con F y comprobar Y ⊆ X⁺; repetir para cada DF de F con G. Si una inclusión falla, registrar el cierre y la DF testigo. Una diferencia de notación no implica una diferencia lógica. El script verificar-df.py automatiza ambas pruebas con atributos calificados; el archivo F.json es la cubierta propia. No hay dictamen de equivalencia hasta recibir G.

## Tabla desnormalizada intencional
La migración 001 construye ficha(producto_id, producto, categoria_id, categoria) con INSERT/SELECT implícito en CREATE TABLE AS sobre los registros de la farmacia. En ficha, producto_id determina la fila y categoria_id ↔ categoria. La clave es producto_id. No hay dependencia parcial de clave simple, así que está en 2FN. categoria_id → categoria viola 3FN porque categoria_id no es superclave de ficha y categoria no es primo. También incumple 3FN la flecha inversa.

Se proyecta clase(categoria_id,categoria) y articulo(producto_id,producto,categoria_id). El atributo común categoria_id determina toda clase, por lo que la reunión es sin pérdida. Ambas proyecciones están en BCNF. articulo conserva producto_id → producto,categoria_id; clase conserva las dos direcciones entre identificador y nombre. Por transitividad se recupera producto_id → categoria. La migración compara la ficha inicial con la vista reconstruida mediante EXCEPT ALL en ambos sentidos dentro de una transacción y sólo entonces descarta la copia plana. Las diez tablas operativas mantienen los datos de origen.
