
-- Volumen mensual y comparación con el mes anterior
WITH mensual AS (
    SELECT
        account_id,
        DATE_TRUNC('month', tx_timestamp) AS mes,
        SUM(amount) AS volumen_mensual
    FROM transactions
    GROUP BY account_id, DATE_TRUNC('month', tx_timestamp)
),
comparacion AS (
    SELECT
        account_id,
        mes,
        volumen_mensual,
        LAG(mes) OVER (
            PARTITION BY account_id ORDER BY mes
        ) AS mes_anterior,
        LAG(volumen_mensual) OVER (
            PARTITION BY ac
count_id ORDER BY mes
        ) AS volumen_anterior
    FROM mensual
)
SELECT *,
    volumen_mensual - volumen_anterior AS diferencia
FROM comparacion
ORDER BY account_id, mes;

-- Comprobar los grupos mensuales
SELECT
    DATE_TRUNC('month', tx_timestamp) AS mes,
    COUNT(DISTINCT account_id) AS cuentas,
    COUNT(*) AS eventos,
    SUM(amount) AS volumen
FROM transactions
GROUP BY DATE_TRUNC('month', tx_timestamp)
ORDER BY mes;
