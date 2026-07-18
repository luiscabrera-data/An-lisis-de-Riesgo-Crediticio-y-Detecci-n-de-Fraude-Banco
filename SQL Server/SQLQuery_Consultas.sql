USE Banco2

SELECT TOP 5 * FROM Clientes_Clean 
SELECT TOP 5 * FROM Cuentas_Clean
SELECT TOP 5 * FROM Tarjetas_Clean
SELECT TOP 5 * FROM Prestamos_Clean
SELECT TOP 5 * FROM Transacciones_Clean;


----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-------------------------------------- PREGUNTAS PARA RESOLVER EL POBREMA GENERAL ------------------------------------------------------------------------------------------------
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- ¿Qué transacciones ocurrieron entre 12:00am y 5:00am y qué porcentaje representan del total?

WITH total_general AS (
    SELECT COUNT(*) AS total 
    FROM Transacciones_Clean
),
total_nocturno AS (
    SELECT COUNT(*) AS nocturnas 
    FROM Transacciones_Clean
    WHERE DATEPART(HOUR, fecha_hora) BETWEEN 0 AND 4
)
SELECT 
tn.nocturnas,
ROUND(tn.nocturnas * 100.0 / NULLIF(tg.total, 0), 2) AS porcentaje
FROM total_general as tg
CROSS JOIN total_nocturno as tn;

-- ¿Qué clientes realizaron transacciones que superan 3 veces su propio monto promedio histórico?

WITH promedio_cliente AS (
    SELECT c.dni, c.nombre, c.apellido_paterno, t.id_transaccion, t.fecha_hora, t.monto, 
    AVG(t.monto) OVER(PARTITION BY c.dni) AS promedio_historico
    FROM Clientes_Clean c
    INNER JOIN Cuentas_Clean cu ON c.dni = cu.dni_cliente
    INNER JOIN Transacciones_Clean t ON cu.numero_cuenta = t.numero_cuenta
)
SELECT dni, nombre, apellido_paterno, id_transaccion, fecha_hora, monto, promedio_historico
FROM promedio_cliente
WHERE monto > promedio_historico * 3
ORDER BY monto DESC;

WITH promedio_cliente AS (
    SELECT c.dni, c.nombre, c.apellido_paterno, t.id_transaccion, t.fecha_hora, t.monto, 
    AVG(t.monto) OVER(PARTITION BY c.dni) AS promedio_historico
    FROM Clientes_Clean c
    INNER JOIN Cuentas_Clean cu ON c.dni = cu.dni_cliente
    INNER JOIN Transacciones_Clean t ON cu.numero_cuenta = t.numero_cuenta
),
sospechosos AS (
    SELECT dni, nombre, apellido_paterno, id_transaccion, monto
    FROM promedio_cliente
    WHERE monto > promedio_historico * 3
)
SELECT dni, nombre, apellido_paterno, COUNT(*) AS cantidad_casos
FROM sospechosos
GROUP BY dni, nombre, apellido_paterno
HAVING COUNT(*) > 1
ORDER BY cantidad_casos DESC




-- ¿Qué porcentaje de tarjetas activas no registra transacciones en los últimos 90 días?

WITH ultima_fecha AS (
    SELECT MAX(fecha_hora) AS fecha_maxima
    FROM Transacciones_Clean
),
transacciones_90_dias AS (
    SELECT DISTINCT numero_cuenta
    FROM Transacciones_Clean t
    CROSS JOIN ultima_fecha u
    WHERE t.fecha_hora >= DATEADD(DAY,-90,u.fecha_maxima)
)
SELECT
    COUNT(numero_tarjeta_enmascarado) AS tarjetas_activas, SUM(CASE WHEN tr.numero_cuenta IS NULL THEN 1 ELSE 0 END) AS tarjetas_sin_movimiento,
    ROUND(SUM( CASE WHEN tr.numero_cuenta IS NULL THEN 1 ELSE 0 END) * 100.0 / NULLIF(COUNT(*),0),2) AS porcentaje
FROM Tarjetas_Clean ta
INNER JOIN Cuentas_Clean cu ON ta.numero_cuenta = cu.numero_cuenta
LEFT JOIN transacciones_90_dias tr ON cu.numero_cuenta = tr.numero_cuenta   
WHERE ta.estado_tarjeta = 'Activa';


-- ¿Qué cuentas presentan más de 10 transacciones en un mismo día? 
SELECT 
    c.numero_cuenta, 
    CAST(t.fecha_hora AS DATE) AS fecha, 
    COUNT(t.id_transaccion) AS cantidad_transacciones
FROM Cuentas_Clean c
INNER JOIN Transacciones_Clean t ON c.numero_cuenta = t.numero_cuenta
GROUP BY c.numero_cuenta, CAST(t.fecha_hora AS DATE)
HAVING COUNT(t.id_transaccion) > 10
ORDER BY cantidad_transacciones DESC;


-- ¿Qué distritos concentran más transacciones nocturnas o de monto elevado?

WITH transacciones_riesgo AS (
    SELECT 
        c.dni, c.departamento, c.distrito,
        t.id_transaccion, t.fecha_hora, t.monto,
        AVG(t.monto) OVER(PARTITION BY c.dni) AS promedio_historico
    FROM Clientes_Clean c
    INNER JOIN Cuentas_Clean cu ON c.dni = cu.dni_cliente
    INNER JOIN Transacciones_Clean t ON cu.numero_cuenta = t.numero_cuenta
)
SELECT 
    departamento, 
    distrito, 
    COUNT(id_transaccion) AS total_transacciones_riesgo
FROM transacciones_riesgo
WHERE DATEPART(HOUR, fecha_hora) BETWEEN 0 AND 4 
   OR monto > promedio_historico * 3
GROUP BY departamento, distrito
ORDER BY total_transacciones_riesgo DESC;


SELECT distrito, COUNT(DISTINCT dni) AS clientes_totales
FROM Clientes_Clean

WHERE distrito = 'Chiclayo'
GROUP BY distrito;

-- ¿Qué canales concentran más transacciones rechazadas o anuladas?

WITH total_canal AS (
    SELECT canal, COUNT(*) AS total_transacciones
    FROM Transacciones_Clean
    GROUP BY canal
),
rechazos_canal AS (
    SELECT canal, COUNT(*) AS total_rechazadas
    FROM Transacciones_Clean
    WHERE estado_transaccion IN ('Rechazada','Anulada')
    GROUP BY canal
)
SELECT
    tc.canal, tc.total_transacciones,
    ISNULL(rc.total_rechazadas,0) AS total_rechazadas,
    ROUND(ISNULL(rc.total_rechazadas,0) * 100.0 / NULLIF(tc.total_transacciones,0),2) AS porcentaje_rechazo
FROM total_canal tc
LEFT JOIN rechazos_canal rc ON tc.canal = rc.canal
ORDER BY porcentaje_rechazo DESC;

-- ¿Cuál es la tasa de morosidad por tipo de préstamo y segmento de cliente?

WITH prestamos_cliente AS (
    SELECT p.tipo_prestamo, c.segmento, p.estado_credito
    FROM Prestamos_Clean p
    INNER JOIN Clientes_Clean c ON p.dni_cliente = c.dni
)

SELECT tipo_prestamo, segmento, COUNT(*) AS total_creditos,
    SUM(
        CASE
            WHEN estado_credito IN (
                'CON ATRASO 61-90',
                'CON ATRASO 90+',
                'CASTIGADO'
            )
            THEN 1
            ELSE 0
        END
    ) AS creditos_morosos,

    ROUND(SUM(
            CASE
                WHEN estado_credito IN (
                    'CON ATRASO 61-90',
                    'CON ATRASO 90+',
                    'CASTIGADO'
                )
                THEN 1
                ELSE 0
            END
        ) * 100.0 /

        NULLIF(COUNT(*),0)

    ,2) AS tasa_morosidad

FROM prestamos_cliente

GROUP BY tipo_prestamo, segmento

ORDER BY tasa_morosidad DESC;

-- ¿Existe relación entre clientes morosos y clientes con transacciones de riesgo? 




WITH clientes_morosos AS (

    SELECT DISTINCT
        dni_cliente

    FROM Prestamos_Clean

    WHERE estado_credito IN (
        'CON ATRASO 61-90',
        'CON ATRASO 90+',
        'CASTIGADO'
    )

),

clientes_riesgo AS (

    SELECT DISTINCT
        dni

    FROM (

        SELECT
            c.dni,
            t.fecha_hora,
            t.monto,
            AVG(t.monto) OVER(PARTITION BY c.dni) AS promedio_historico

        FROM Clientes_Clean c

        INNER JOIN Cuentas_Clean cu
            ON c.dni = cu.dni_cliente

        INNER JOIN Transacciones_Clean t
            ON cu.numero_cuenta = t.numero_cuenta

    ) x

    WHERE DATEPART(HOUR, fecha_hora) BETWEEN 0 AND 4
       OR monto > promedio_historico * 3

),

cruce AS (

    SELECT
        cm.dni_cliente

    FROM clientes_morosos cm

    INNER JOIN clientes_riesgo cr

        ON cm.dni_cliente = cr.dni

)

SELECT

    (SELECT COUNT(*) FROM clientes_morosos) AS total_morosos,

    (SELECT COUNT(*) FROM clientes_riesgo) AS total_riesgo,

    (SELECT COUNT(*) FROM cruce) AS clientes_en_ambos,

    ROUND(
        (SELECT COUNT(*) FROM cruce) * 100.0 /
        NULLIF((SELECT COUNT(*) FROM clientes_morosos),0)
    ,2) AS porcentaje_morosos_con_riesgo,

    ROUND(
        (SELECT COUNT(*) FROM cruce) * 100.0 /
        NULLIF((SELECT COUNT(*) FROM clientes_riesgo),0)
    ,2) AS porcentaje_riesgo_morosos;