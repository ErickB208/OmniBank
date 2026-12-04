
-- 1. Consultar el evento auditado y extraer el nuevo balance
SELECT
    event_id,
    record_id,
    recorded_at,
    payload->>'new_balance' AS new_balance
FROM audit.universal_cdc_ledger
WHERE event_type = 'BALANCE_UPDATED';

-- 2. Refrescar la vista materializada
REFRESH MATERIALIZED VIEW CONCURRENTLY
analytics.mv_monthly_account_volume;

-- 3. Obtener el total de movimientos y volumen de la materializada
SELECT
    SUM(tx_count) AS total_movimientos,
    SUM(gross_volume) AS volumen_total
FROM analytics.mv_monthly_account_volume;

-- 4. Comparar directamente con la tabla de transacciones
SELECT
    COUNT(*) AS total_movimientos,
    SUM(amount) AS volumen_total
FROM core.transactions;

-- 5. Consultar el ledger usando el operador ? de JSONB
SELECT event_id, record_id, recorded_at, payload
FROM audit.universal_cdc_ledger
WHERE payload ? 'new_balance';

-- 6. Consultar registros recientes usando la marca temporal
SELECT event_id, record_id, recorded_at
FROM audit.universal_cdc_ledger
WHERE recorded_at >= CURRENT_TIMESTAMP - INTERVAL '30 days';

-- 7. Consultar la ventana de revisión usando el operador @>
SELECT window_id, review_period
FROM audit.review_windows
WHERE review_period @> TIMESTAMPTZ '2026-09-15 00:00:00+00';

-- 8. Revisar los planes de ejecución
EXPLAIN (ANALYZE, BUFFERS)
SELECT event_id, record_id, recorded_at, payload
FROM audit.universal_cdc_ledger
WHERE payload ? 'new_balance';

EXPLAIN (ANALYZE, BUFFERS)
SELECT event_id, record_id, recorded_at
FROM audit.universal_cdc_ledger
WHERE recorded_at >= CURRENT_TIMESTAMP - INTERVAL '30 days';

EXPLAIN (ANALYZE, BUFFERS)
SELECT window_id, review_period
FROM audit.review_windows
WHERE review_period @> TIMESTAMPTZ '2026-09-15 00:00:00+00';
