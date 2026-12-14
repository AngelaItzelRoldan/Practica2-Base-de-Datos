-- 21. Lista el nombre completo de todos los profesores con su departamento
SELECT p.nombre||' '||p.apellido AS profesor,d.nombre AS departamento FROM profesores p LEFT JOIN departamentos d ON d.id_departamento=p.id_departamento ORDER BY p.dni;

-- 22. ¿Cuántos estudiantes están inscritos en asignaturas del departamento 'Ciencias de la Computación'?
SELECT count(DISTINCT i.matricula_estudiante) AS alumnos FROM inscripciones i JOIN grupos g USING(id_grupo) JOIN asignaturas a ON a.codigo=g.codigo_asignatura JOIN departamentos d ON d.id_departamento=a.id_departamento WHERE d.nombre='Ciencias de la Computación';

-- 23. Muestra todas las asignaturas con sus prerequisitos (nombre de ambas)
SELECT a.nombre AS materia,b.nombre AS requisito FROM asignaturas a LEFT JOIN prerequisitos r ON r.asignatura=a.codigo LEFT JOIN asignaturas b ON b.codigo=r.prerequisito ORDER BY a.codigo,b.codigo;

-- 24. ¿Cuántos profesores de categoría 'TIT' imparten grupos en semestre 2024-1?
SELECT count(DISTINCT p.dni) AS profesores FROM profesores p JOIN grupos g ON g.dni_profesor=p.dni WHERE p.categoria='TIT' AND g.semestre='2024-1';

-- 25. ¿Cuántos estudiantes tienen como tutor a un profesor del departamento 'Matemáticas'?
SELECT count(*) AS alumnos FROM estudiantes e JOIN profesores p ON p.dni=e.tutor_dni JOIN departamentos d USING(id_departamento) WHERE d.nombre='Matemáticas';

-- 26. ¿Cuál es el nombre del profesor con el salario más alto?
SELECT nombre,apellido,salario FROM profesores WHERE salario=(SELECT max(salario) FROM profesores) ORDER BY dni;

-- 27. ¿Cuántos profesores ganan más que el salario promedio?
SELECT count(*) AS profesores FROM profesores WHERE salario>(SELECT avg(salario) FROM profesores);

-- 28. ¿Cuál es el nombre del estudiante con el promedio más alto?
SELECT nombre,apellido,promedio FROM estudiantes WHERE promedio=(SELECT max(promedio) FROM estudiantes) ORDER BY matricula;

-- 29. ¿Cuántas asignaturas tienen más créditos totales (teoría+práctica) que el promedio?
SELECT count(*) AS materias FROM asignaturas WHERE creditos_teoria+creditos_practica>(SELECT avg(creditos_teoria+creditos_practica) FROM asignaturas);

-- 30. ¿Qué departamento tiene el mayor presupuesto? (nombre)
SELECT nombre,presupuesto FROM departamentos WHERE presupuesto=(SELECT max(presupuesto) FROM departamentos) ORDER BY nombre;

-- 31. ¿Qué departamento tiene más profesores? (nombre y cantidad)
WITH t AS (SELECT d.id_departamento,d.nombre,count(p.dni) AS n FROM departamentos d LEFT JOIN profesores p USING(id_departamento) GROUP BY d.id_departamento,d.nombre) SELECT nombre,n FROM t WHERE n=(SELECT max(n) FROM t) ORDER BY nombre;

-- 32. ¿Qué profesor imparte más grupos en semestre 2024-1? (nombre completo)
WITH t AS (SELECT p.dni,p.nombre,p.apellido,count(*) AS n FROM profesores p JOIN grupos g ON g.dni_profesor=p.dni WHERE g.semestre='2024-1' GROUP BY p.dni,p.nombre,p.apellido) SELECT nombre,apellido,n FROM t WHERE n=(SELECT max(n) FROM t) ORDER BY dni;

-- 33. ¿Cuántos estudiantes tiene cada tutor? (solo tutores con más de 2 estudiantes)
SELECT p.dni,p.nombre,p.apellido,count(*) AS alumnos FROM profesores p JOIN estudiantes e ON e.tutor_dni=p.dni GROUP BY p.dni,p.nombre,p.apellido HAVING count(*)>2 ORDER BY p.dni;

-- 34. ¿Cuál es el promedio de calificaciones finales de estudiantes aprobados?
SELECT round(avg(calificacion_final),2) AS promedio FROM inscripciones WHERE estado='Aprobado';

-- 35. ¿Cuántas asignaturas hay por cada nivel? (Básico, Intermedio, Avanzado, Especialización)
SELECT nivel,count(*) AS materias FROM asignaturas GROUP BY nivel ORDER BY nivel;

-- 36. ¿Cuántos grupos están al límite o sobrecupo (inscritos >= cupo)?
SELECT count(*) AS grupos_llenos FROM grupos WHERE inscritos>=cupo;

-- 37. ¿Cuántas asignaturas NO tienen prerequisitos?
SELECT count(*) AS materias FROM asignaturas a WHERE NOT EXISTS (SELECT 1 FROM prerequisitos r WHERE r.asignatura=a.codigo);

-- 38. ¿Cuántos profesores NO imparten grupos en el semestre 2024-1?
SELECT count(*) AS profesores FROM profesores p WHERE NOT EXISTS (SELECT 1 FROM grupos g WHERE g.dni_profesor=p.dni AND g.semestre='2024-1');

-- 39. ¿Cuántos estudiantes tienen promedio superior al promedio general?
SELECT count(*) AS estudiantes FROM estudiantes WHERE promedio>(SELECT avg(promedio) FROM estudiantes);

-- 40. ¿Cuál es la asignatura más popular (más inscripciones) en semestre 2024-1?
WITH t AS (SELECT a.codigo,a.nombre,count(i.id_inscripcion) AS n FROM asignaturas a JOIN grupos g ON g.codigo_asignatura=a.codigo LEFT JOIN inscripciones i USING(id_grupo) WHERE g.semestre='2024-1' GROUP BY a.codigo,a.nombre) SELECT codigo,nombre,n FROM t WHERE n=(SELECT max(n) FROM t) ORDER BY codigo;
