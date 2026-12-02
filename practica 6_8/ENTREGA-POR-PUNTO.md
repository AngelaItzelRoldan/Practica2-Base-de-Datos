# Prácticas 6, 7 y 8 · mapa de entrega ISC

Las rutas de esta tabla parten de la raíz del repositorio. La carpeta `P/` en la tabla representa exactamente `practica6-8/`. Descomprime el ZIP y conserva su estructura. Trabaja en la rama `practica6-8`, creada desde `main`.

|Punto de la consigna|Qué subir|Qué hace y cómo acreditarlo|
|---|---|---|
|Continuidad de 4 y 5|P/base/, P/agua/, P/migraciones/|Se reconstruye el punto de partida. El SQL inicial crea diez relaciones y la carga nueva de farmacia respeta claves y referencias. En agua se importan los dos CSV originales y se ejecuta el ETL. La discontinuidad respecto de las prácticas anteriores queda declarada en el README.|
|1.1 · Pautas de diseño|P/normalizacion.md|Identifica el hecho representado por cada fila y evalúa las cuatro pautas.|
|1.2.1–1.2.3 · Dependencias, cierres y cubierta|P/normalizacion.md y P/F.json|Relaciona las DF con reglas del negocio, calcula claves por cierre, separa los lados derechos y justifica las reducciones.|
|1.2.4 · Intercambio|P/verificar-df.py, P/F.json y, cuando se reciba, P/G.json y la comparación en P/normalizacion.md|Otro equipo aporta sus DF. Calificar cada atributo como tabla.columna. El verificador imprime cada cierre, incluido el que revele una diferencia. Conservar el conjunto original, los nombres y la fecha del intercambio.|
|1.3 · Formas normales y migración|P/normalizacion.md y P/migraciones/001-catalogo.sql|Clasifica las diez tablas. Construye una ficha plana con filas existentes, la descompone, conserva sus DF y verifica la reconstrucción en los dos sentidos antes de confirmar la transacción.|
|1.4 · Almacén asignado|P/almacen-y-formas-normales.md y P/agua/|Explica las DF territoriales y temporales, el bimestre, las dimensiones sin DF transitiva demostrada y la relación auxiliar de proximidad.|
|2.1 · Muestra de RelaX|P/relax/exportar-grupo.py, P/relax/columnas.json y P/relax/grupo.txt|Exporta entre 10 y 30 filas por tabla operativa con filtros de claves foráneas. El comando principal regenera el grupo.|
|2.2 · Consultas del equipo|P/algebra.md, P/consultas/01.sql a 13.sql, P/consultas/indice.json, P/evidencias/|01–03 selección y proyección, 04–06 conjuntos, 07 cartesiano, 08–10 reuniones, 11–12 agrupación y 13 división. Cada sección contiene pregunta, expresión y SQL. El contenedor coteja todas las filas con el motor de RelaX. Agregar las capturas PNG reales junto a los CSV.|
|2.3 · Álgebra del agua|P/almacen-y-formas-normales.md, P/consultas/agua/, P/evidencias/agua-*-sql.csv|Tres consultas documentadas en los proyectos originales, su álgebra, árboles, operaciones principales y resultados.|
|Parte 3 · Ejecución reproducible|compose.yaml, .env.example y README.md en la raíz. P/Dockerfile, P/base/, P/migraciones/, P/agua/, P/relax/ y P/consultas/|Un comando inicializa dos gestores con volúmenes persistentes, migra los datos, exporta el grupo y ejecuta las consultas. Se incluyen credenciales académicas.|
|Parte 3 · Prueba de clon limpio|README.md|Otro integrante clona en otra carpeta. Debe registrar nombre, fecha, SHA exacto probado y resultado real. El README explica cómo aislar los volúmenes durante esa prueba.|
|Individual · David|P/integrantes/Garcia-Fernandez-David.md, P/consultas/14.sql a 16.sql, CSV y PNG 14–16|Reunión externa de productos y lotes, proveedores por precio y existencias por producto. Revisar el borrador, personalizar la explicación y firmarlo.|
|Individual · Valeria|P/integrantes/Altamirano-Rodriguez-Valeria.md, P/consultas/17.sql a 19.sql, CSV y PNG 17–19|Categorías aun sin productos, máximo por fabricante y compras con otros artículos. Revisar, explicar y firmar.|
|Individual · Angela|P/integrantes/Roldan-Rumbo-Angela-Itzel.md, P/consultas/20.sql a 22.sql, CSV y PNG 20–22|División por el conjunto de artículos de una compra, adquisiciones por precio y ventas por método de pago. Revisar, explicar y firmar.|
|Cierre y autoría|Historial de la rama, PR y README.md|Cada integrante registra su trabajo en días distintos. Otro integrante revisa el PR y el equipo lo fusiona. La declaración de IA está en el README.|

## Capturas y comparación

Después del comando principal, desde la raíz se pueden intentar las 22 capturas en el navegador del contenedor con `docker compose -f compose.yaml --profile evidencia run --build --rm capturas`. Requiere acceso a la página de RelaX y a la imagen de Playwright. Comprueba que en cada PNG se lean el árbol y el resultado de la consulta correspondiente. El archivo CSV contiene el resultado completo cuando la interfaz lo pagina. La guía incluye el procedimiento manual si el editor cambia. El comando de captura se proporciona para ejecutarlo en el equipo con Docker.

## Intercambio con el otro equipo

Por ejemplo, la DF «el número de venta identifica al método de pago» se escribe `[["venta.id"],"venta.metodopago"]`. G.json es una lista JSON de DF de este tipo, una por cada atributo determinado. Si el otro equipo usa nombres distintos, documentar las equivalencias antes de calcular cierres. Guardar la salida desde PowerShell:

```powershell
python practica6-8/verificar-df.py practica6-8/G.json | Out-File -Encoding utf8 practica6-8/evidencias/intercambio-df.txt
```

En la explicación final registra si se cumple F ⊨ G y si se cumple G ⊨ F. Si alguna falla, incluye la dependencia concreta y los atributos que faltaron en el cierre. Entregar un intercambio auténtico requiere la participación del otro equipo.
