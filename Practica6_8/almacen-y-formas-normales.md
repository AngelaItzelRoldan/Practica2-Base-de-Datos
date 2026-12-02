# Consumo de agua en CDMX
Fuente: https://github.com/gabrielhuav/Data_Warehouse_static/tree/b9366f0014b5bfc401b927f318daaab6f4bc2163/warehouse . Se usa el DDL y el ETL de esta revisión, incluido 2_geo.sql.
  
|Relación|Claves y dependencias del dominio|Forma y decisión|
|---|---|---|
|dim_tiempo|id_tiempo → fecha, año, mes, día, bimestre. Para fechas válidas, fecha → año, mes, día y mes → bimestre.|Con id y fecha como claves simples del calendario, 2FN. Mes determina bimestre sin ser superclave. Se conserva para filtrar y agrupar sin recalcular. La columna fecha admite NULL en el DDL, aunque el calendario poblado usa fechas.|
|dim_ubicacion|id_ubicacion → alcaldía, colonia, latitud, longitud. El ETL agrupa por (alcaldía,colonia) para calcular el centroide.|BCNF bajo la identidad territorial del ETL, sin DF transitiva demostrada. El nombre de colonia solo no identifica alcaldía. Repetir el nombre de alcaldía facilita agrupar por territorio. La pareja natural carece de UNIQUE en el DDL.|
|dim_indice_des|id_indice_des → indice_des. El ETL extrae etiquetas distintas.|BCNF. Ninguna dependencia intermedia con solo estos dos atributos. La etiqueta directa evita otro catálogo.|
|dim_ubicacion_adyacencia|(id_origen,id_vecino) → distancia_km para un cálculo dado.|BCNF según la regla del par dirigido, aunque el ETL no declara PK. Es una tabla auxiliar de pares próximos. Materializar la distancia evita repetir el cálculo. Si se mueven los centroides, se debe regenerar.|

Desnormalizar conviene al leer agregados repetidamente cuando el ETL controla la actualización conjunta. En farmacia el inventario cambia con compras y ventas. Si se materializa la existencia total, cada movimiento debe actualizarse en la misma transacción y reconciliarse con la suma por lote.

## Tres consultas existentes
Las dos primeras están en proyecto-asignado/levantamiento.md del equipo. La tercera está en warehouse/scripts/consulta.sql del repositorio original. El ejecutor muestra sus resultados sobre la base de agua.

1. Cantidad de hechos de consumo. Árbol: γ count(id_fact) → registros (fact_consumo_agua). El conteo recorre los hechos.
2. Catálogo de niveles. Árbol: π id_indice_des, indice_des (dim_indice_des). La lectura del catálogo basta. La proyección conserva su clave.
3. Consumo y clima por bimestre. Unir cada tabla de hechos con dim_tiempo por id_tiempo. En clima extender cada fila con calor = 1 si temp_maxima ≥ 28 y 0 en otro caso, y frío = 1 si temp_minima ≤ 10 y 0 en otro caso. Agrupar ambas ramas antes de unirlas evita multiplicar las mediciones. Los agregados y las reuniones sobre hechos concentran el trabajo.

```text
C = fact_clima ⋈ fact_clima.id_tiempo=dim_tiempo.id_tiempo dim_tiempo
A = fact_consumo_agua ⋈ fact_consumo_agua.id_tiempo=dim_tiempo.id_tiempo dim_tiempo
CB = γ anio,bimestre; round(avg(temp_promedio),2)→temp_promedio, sum(calor)→dias_ola_calor, sum(frío)→dias_frio, sum(lluvia_total)→total_lluvia (extender(C))
AB = γ anio,bimestre; sum(consumo_total)→total_agua (A)
R = ordenar por anio,bimestre (AB ⋈ CB)
```
```mermaid
flowchart TD
  O[Orden por año y bimestre] --> J[Reunión por año y bimestre]
  J --> A[Agrupar consumo]
  J --> C[Agrupar clima]
  A --> U[Unir hechos de agua y calendario]
  C --> E[Calcular indicadores diarios]
  E --> V[Unir hechos de clima y calendario]
```


### Árboles de las dos consultas de documentación

```mermaid
flowchart TD
  A["γ contar id_fact"] --> B["fact_consumo_agua"]
```

```mermaid
flowchart TD
  A["π id_indice_des, indice_des"] --> B["dim_indice_des"]
```

### Comprobación sobre los CSV de origen

La carga de comprobación produjo 70 886 hechos de consumo y cuatro niveles de desarrollo. La consulta bimestral devolvió tres filas correspondientes a los bimestres con mediciones de ambas fuentes. Se conserva el detalle en evidencias/agua-01-sql.csv a agua-03-sql.csv. El ejecutor vuelve a calcular los tres resultados en PostgreSQL. Las coordenadas y las distancias se construyen mediante 2_geo.sql durante la inicialización del contenedor.
