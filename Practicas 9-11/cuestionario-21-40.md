# 3.2 · Universidad avanzada

Resultados calculados en SQLite con los datos incluidos. Los CSV se actualizan con PostgreSQL al ejecutar Compose. En la consulta 19 se usó MAX en SQLite por tratarse de un conjunto no vacío sin nulos.

El conteo oficial de la pregunta 36 se toma antes del recálculo. Los máximos conservan todos los empates. En la 22 se cuentan estudiantes distintos y en la 40 se suman inscripciones de todos los grupos de cada asignatura.

## 21. Lista el nombre completo de todos los profesores con su departamento

~~~sql
SELECT p.nombre||' '||p.apellido AS profesor,d.nombre AS departamento FROM profesores p LEFT JOIN departamentos d ON d.id_departamento=p.id_departamento ORDER BY p.dni;
~~~

**15 filas** · [CSV](evidencias/U21.csv)

| profesor | departamento |
| --- | --- |
| Ana García Martínez | Ciencias de la Computación |
| Luis Pérez Rodríguez | Ciencias de la Computación |
| María López Fernández | Matemáticas |
| Carlos Ruiz Sánchez | Ingeniería de Software |
| Laura Gómez Torres | Ingeniería de Software |
| Jorge Martín Díaz | Sistemas de Información |
| Patricia Hernández Cruz | Inteligencia Artificial |
| Roberto Silva Moreno | Ciencias de la Computación |
| Carmen Vega Ramírez | Inteligencia Artificial |
| Miguel Torres Castillo | Redes y Telecomunicaciones |
| Elena Jiménez Ortiz | Redes y Telecomunicaciones |
| Fernando Castro Mora | Seguridad Informática |
| Isabel Ramos Vargas | Seguridad Informática |
| Diego Flores Núñez | Matemáticas |
| Sofía Mendoza Cruz | Sistemas de Información |

## 22. ¿Cuántos estudiantes están inscritos en asignaturas del departamento 'Ciencias de la Computación'?

~~~sql
SELECT count(DISTINCT i.matricula_estudiante) AS alumnos FROM inscripciones i JOIN grupos g USING(id_grupo) JOIN asignaturas a ON a.codigo=g.codigo_asignatura JOIN departamentos d ON d.id_departamento=a.id_departamento WHERE d.nombre='Ciencias de la Computación';
~~~

**1 filas** · [CSV](evidencias/U22.csv)

| alumnos |
| --- |
| 7 |

## 23. Muestra todas las asignaturas con sus prerequisitos (nombre de ambas)

~~~sql
SELECT a.nombre AS materia,b.nombre AS requisito FROM asignaturas a LEFT JOIN prerequisitos r ON r.asignatura=a.codigo LEFT JOIN asignaturas b ON b.codigo=r.prerequisito ORDER BY a.codigo,b.codigo;
~~~

**25 filas** · [CSV](evidencias/U23.csv)

| materia | requisito |
| --- | --- |
| Introducción a la Programación | NULL |
| Estructuras de Datos | Introducción a la Programación |
| Algoritmos Avanzados | Estructuras de Datos |
| Bases de Datos | Estructuras de Datos |
| Inteligencia Artificial | Algoritmos Avanzados |
| Inteligencia Artificial | Álgebra Lineal |
| Aprendizaje Automático | Inteligencia Artificial |
| Aprendizaje Automático | Matemáticas Discretas |
| Deep Learning | Aprendizaje Automático |
| Cálculo I | NULL |
| Cálculo II | Cálculo I |
| Álgebra Lineal | Cálculo II |
| Matemáticas Discretas | Álgebra Lineal |
| Redes de Computadoras | NULL |
| Redes Avanzadas | Redes de Computadoras |
| Ingeniería de Software I | NULL |
| Ingeniería de Software II | Ingeniería de Software I |
| Arquitectura de Software | Ingeniería de Software II |
| Fundamentos de Seguridad | NULL |
| Criptografía | Matemáticas Discretas |
| Criptografía | Fundamentos de Seguridad |
| Ethical Hacking | Criptografía |
| Sistemas de Información | NULL |
| Business Intelligence | Bases de Datos |
| Business Intelligence | Sistemas de Información |

## 24. ¿Cuántos profesores de categoría 'TIT' imparten grupos en semestre 2024-1?

~~~sql
SELECT count(DISTINCT p.dni) AS profesores FROM profesores p JOIN grupos g ON g.dni_profesor=p.dni WHERE p.categoria='TIT' AND g.semestre='2024-1';
~~~

**1 filas** · [CSV](evidencias/U24.csv)

| profesores |
| --- |
| 6 |

## 25. ¿Cuántos estudiantes tienen como tutor a un profesor del departamento 'Matemáticas'?

~~~sql
SELECT count(*) AS alumnos FROM estudiantes e JOIN profesores p ON p.dni=e.tutor_dni JOIN departamentos d USING(id_departamento) WHERE d.nombre='Matemáticas';
~~~

**1 filas** · [CSV](evidencias/U25.csv)

| alumnos |
| --- |
| 2 |

## 26. ¿Cuál es el nombre del profesor con el salario más alto?

~~~sql
SELECT nombre,apellido,salario FROM profesores WHERE salario=(SELECT max(salario) FROM profesores) ORDER BY dni;
~~~

**1 filas** · [CSV](evidencias/U26.csv)

| nombre | apellido | salario |
| --- | --- | --- |
| Patricia | Hernández Cruz | 60000 |

## 27. ¿Cuántos profesores ganan más que el salario promedio?

~~~sql
SELECT count(*) AS profesores FROM profesores WHERE salario>(SELECT avg(salario) FROM profesores);
~~~

**1 filas** · [CSV](evidencias/U27.csv)

| profesores |
| --- |
| 6 |

## 28. ¿Cuál es el nombre del estudiante con el promedio más alto?

~~~sql
SELECT nombre,apellido,promedio FROM estudiantes WHERE promedio=(SELECT max(promedio) FROM estudiantes) ORDER BY matricula;
~~~

**1 filas** · [CSV](evidencias/U28.csv)

| nombre | apellido | promedio |
| --- | --- | --- |
| Carmen | Flores Vega | 9.5 |

## 29. ¿Cuántas asignaturas tienen más créditos totales (teoría+práctica) que el promedio?

~~~sql
SELECT count(*) AS materias FROM asignaturas WHERE creditos_teoria+creditos_practica>(SELECT avg(creditos_teoria+creditos_practica) FROM asignaturas);
~~~

**1 filas** · [CSV](evidencias/U29.csv)

| materias |
| --- |
| 6 |

## 30. ¿Qué departamento tiene el mayor presupuesto? (nombre)

~~~sql
SELECT nombre,presupuesto FROM departamentos WHERE presupuesto=(SELECT max(presupuesto) FROM departamentos) ORDER BY nombre;
~~~

**1 filas** · [CSV](evidencias/U30.csv)

| nombre | presupuesto |
| --- | --- |
| Inteligencia Artificial | 600000 |

## 31. ¿Qué departamento tiene más profesores? (nombre y cantidad)

~~~sql
WITH t AS (SELECT d.id_departamento,d.nombre,count(p.dni) AS n FROM departamentos d LEFT JOIN profesores p USING(id_departamento) GROUP BY d.id_departamento,d.nombre) SELECT nombre,n FROM t WHERE n=(SELECT max(n) FROM t) ORDER BY nombre;
~~~

**1 filas** · [CSV](evidencias/U31.csv)

| nombre | n |
| --- | --- |
| Ciencias de la Computación | 3 |

## 32. ¿Qué profesor imparte más grupos en semestre 2024-1? (nombre completo)

~~~sql
WITH t AS (SELECT p.dni,p.nombre,p.apellido,count(*) AS n FROM profesores p JOIN grupos g ON g.dni_profesor=p.dni WHERE g.semestre='2024-1' GROUP BY p.dni,p.nombre,p.apellido) SELECT nombre,apellido,n FROM t WHERE n=(SELECT max(n) FROM t) ORDER BY dni;
~~~

**1 filas** · [CSV](evidencias/U32.csv)

| nombre | apellido | n |
| --- | --- | --- |
| Ana | García Martínez | 4 |

## 33. ¿Cuántos estudiantes tiene cada tutor? (solo tutores con más de 2 estudiantes)

~~~sql
SELECT p.dni,p.nombre,p.apellido,count(*) AS alumnos FROM profesores p JOIN estudiantes e ON e.tutor_dni=p.dni GROUP BY p.dni,p.nombre,p.apellido HAVING count(*)>2 ORDER BY p.dni;
~~~

**1 filas** · [CSV](evidencias/U33.csv)

| DNI | nombre | apellido | alumnos |
| --- | --- | --- | --- |
| P001 | Ana | García Martínez | 3 |

## 34. ¿Cuál es el promedio de calificaciones finales de estudiantes aprobados?

~~~sql
SELECT round(avg(calificacion_final),2) AS promedio FROM inscripciones WHERE estado='Aprobado';
~~~

**1 filas** · [CSV](evidencias/U34.csv)

| promedio |
| --- |
| 8.88 |

## 35. ¿Cuántas asignaturas hay por cada nivel? (Básico, Intermedio, Avanzado, Especialización)

~~~sql
SELECT nivel,count(*) AS materias FROM asignaturas GROUP BY nivel ORDER BY nivel;
~~~

**4 filas** · [CSV](evidencias/U35.csv)

| nivel | materias |
| --- | --- |
| Avanzado | 7 |
| Básico | 4 |
| Especialización | 2 |
| Intermedio | 8 |

## 36. ¿Cuántos grupos están al límite o sobrecupo (inscritos >= cupo)?

~~~sql
SELECT count(*) AS grupos_llenos FROM grupos WHERE inscritos>=cupo;
~~~

**1 filas** · [CSV](evidencias/U36.csv)

| grupos_llenos |
| --- |
| 2 |

## 37. ¿Cuántas asignaturas NO tienen prerequisitos?

~~~sql
SELECT count(*) AS materias FROM asignaturas a WHERE NOT EXISTS (SELECT 1 FROM prerequisitos r WHERE r.asignatura=a.codigo);
~~~

**1 filas** · [CSV](evidencias/U37.csv)

| materias |
| --- |
| 6 |

## 38. ¿Cuántos profesores NO imparten grupos en el semestre 2024-1?

~~~sql
SELECT count(*) AS profesores FROM profesores p WHERE NOT EXISTS (SELECT 1 FROM grupos g WHERE g.dni_profesor=p.dni AND g.semestre='2024-1');
~~~

**1 filas** · [CSV](evidencias/U38.csv)

| profesores |
| --- |
| 1 |

## 39. ¿Cuántos estudiantes tienen promedio superior al promedio general?

~~~sql
SELECT count(*) AS estudiantes FROM estudiantes WHERE promedio>(SELECT avg(promedio) FROM estudiantes);
~~~

**1 filas** · [CSV](evidencias/U39.csv)

| estudiantes |
| --- |
| 8 |

## 40. ¿Cuál es la asignatura más popular (más inscripciones) en semestre 2024-1?

~~~sql
WITH t AS (SELECT a.codigo,a.nombre,count(i.id_inscripcion) AS n FROM asignaturas a JOIN grupos g ON g.codigo_asignatura=a.codigo LEFT JOIN inscripciones i USING(id_grupo) WHERE g.semestre='2024-1' GROUP BY a.codigo,a.nombre) SELECT codigo,nombre,n FROM t WHERE n=(SELECT max(n) FROM t) ORDER BY codigo;
~~~

**1 filas** · [CSV](evidencias/U40.csv)

| codigo | nombre | n |
| --- | --- | --- |
| CS102 | Estructuras de Datos | 3 |

