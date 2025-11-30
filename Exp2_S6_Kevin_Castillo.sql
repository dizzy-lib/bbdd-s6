-- Caso 1
SELECT
    p.id_profesional AS "ID",
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre AS "PROFESIONAL",
    COUNT(
        CASE
            WHEN e.cod_sector = 3 THEN 1
        END
    ) AS "NRO ASESORIA BANCA",
    TO_CHAR(
        NVL (
            SUM(
                CASE
                    WHEN e.cod_sector = 3 THEN a.honorario
                END
            ),
            0
        ),
        '$99g999g999',
        'NLS_NUMERIC_CHARACTERS=,.'
    ) AS "MONTO_TOTAL_BANCA",
    COUNT(
        CASE
            WHEN e.cod_sector = 4 THEN 1
        END
    ) AS "NRO ASESORIA RETAIL",
    TO_CHAR(
        NVL (
            SUM(
                CASE
                    WHEN e.cod_sector = 4 THEN a.honorario
                END
            ),
            0
        ),
        '$99g999g999',
        'NLS_NUMERIC_CHARACTERS=,.'
    ) AS "MONTO_TOTAL_RETAL",
    COUNT(*) AS "TOTAL ASESORIAS",
    TO_CHAR(
        NVL (SUM(a.honorario), 0),
        '$99g999g999',
        'NLS_NUMERIC_CHARACTERS=,.'
    ) AS "TOTAL HONORARIOS"
FROM
    profesional p
    JOIN asesoria a ON p.id_profesional = a.id_profesional
    JOIN empresa e ON a.cod_empresa = e.cod_empresa
WHERE
    e.cod_sector IN (3, 4)
    AND p.id_profesional IN (
        SELECT id_profesional
        FROM asesoria a2
            JOIN empresa e2 ON a2.cod_empresa = e2.cod_empresa
        WHERE
            e2.cod_sector = 3
        INTERSECT
        SELECT id_profesional
        FROM asesoria a3
            JOIN empresa e3 ON a3.cod_empresa = e3.cod_empresa
        WHERE
            e3.cod_sector = 4
    )
GROUP BY
    p.id_profesional,
    p.appaterno,
    p.apmaterno,
    p.nombre
ORDER BY p.id_profesional ASC;

-- Caso 2
DROP TABLE REPORTE_MES CASCADE CONSTRAINTS;

CREATE TABLE REPORTE_MES AS
SELECT
    p.id_profesional AS "ID_PROF",
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre AS "NOMBRE_COMPLETO",
    pr.nombre_profesion AS "NOMBRE_PROFESION",
    c.nom_comuna AS "NOM_COMUNA",
    COUNT(a.honorario) AS "NRO_ASESORIAS",
    SUM(a.honorario) AS "MONTO_TOTAL_HONORARIOS",
    ROUND(AVG(a.honorario)) AS "PROMEDIO_HONORARIO",
    ROUND(MIN(a.honorario)) AS "HONORARIO_MINIMO",
    ROUND(MAX(a.honorario)) AS "HONORARIO_MAXIMO"
FROM
    profesional p
    JOIN profesion pr ON p.cod_profesion = pr.cod_profesion
    JOIN comuna c ON p.cod_comuna = c.cod_comuna
    JOIN asesoria a ON p.id_profesional = a.id_profesional
WHERE
    EXTRACT(
        MONTH
        FROM a.fin_asesoria
    ) = 4
    AND EXTRACT(
        YEAR
        FROM a.fin_asesoria
    ) = EXTRACT(
        YEAR
        FROM SYSDATE
    ) - 1
GROUP BY
    p.id_profesional,
    p.appaterno,
    p.apmaterno,
    p.nombre,
    pr.nombre_profesion,
    c.nom_comuna
ORDER BY p.id_profesional ASC;

SELECT * FROM REPORTE_MES;

-- Caso 3
-- REPORTE ANTES DE LA ACTUALIZACION
SELECT SUM(a.honorario) AS "HONORARIO", p.id_profesional, p.numrun_prof, p.sueldo AS "SUELDO"
FROM profesional p
    JOIN asesoria a ON p.id_profesional = a.id_profesional
WHERE
    EXTRACT(
        MONTH
        FROM a.fin_asesoria
    ) = 3
    AND EXTRACT(
        YEAR
        FROM a.fin_asesoria
    ) = EXTRACT(
        YEAR
        FROM SYSDATE
    ) - 1
GROUP BY
    p.id_profesional,
    p.numrun_prof,
    p.sueldo
ORDER BY p.id_profesional;

-- ACTUALIZACION DE SUELDO
UPDATE profesional p
SET
    sueldo = ROUND(
        sueldo * (
            CASE
                WHEN (
                    SELECT SUM(a.honorario)
                    FROM asesoria a
                    WHERE
                        a.id_profesional = p.id_profesional
                        AND EXTRACT(
                            MONTH
                            FROM a.fin_asesoria
                        ) = 3
                        AND EXTRACT(
                            YEAR
                            FROM a.fin_asesoria
                        ) = EXTRACT(
                            YEAR
                            FROM SYSDATE
                        ) - 1
                ) < 1000000 THEN 1.10
                ELSE 1.15
            END
        )
    )
WHERE
    EXISTS (
        SELECT 1
        FROM asesoria a
        WHERE
            a.id_profesional = p.id_profesional
            AND EXTRACT(
                MONTH
                FROM a.fin_asesoria
            ) = 3
            AND EXTRACT(
                YEAR
                FROM a.fin_asesoria
            ) = EXTRACT(
                YEAR
                FROM SYSDATE
            ) - 1
    );

COMMIT;

-- REPORTE DESPUES DE LA ACTUALIZACION
SELECT SUM(a.honorario) AS "HONORARIO", p.id_profesional, p.numrun_prof, p.sueldo AS "SUELDO"
FROM profesional p
    JOIN asesoria a ON p.id_profesional = a.id_profesional
WHERE
    EXTRACT(
        MONTH
        FROM a.fin_asesoria
    ) = 3
    AND EXTRACT(
        YEAR
        FROM a.fin_asesoria
    ) = EXTRACT(
        YEAR
        FROM SYSDATE
    ) - 1
GROUP BY
    p.id_profesional,
    p.numrun_prof,
    p.sueldo
ORDER BY p.id_profesional;