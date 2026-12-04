
-- 1. Verificar la estructura del ledger
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'audit'
  AND table_name = 'universal_cdc_ledger'
ORDER BY ordinal_position;

-- 2. Inspeccionar el evento de cambio de balance
SELECT
    event_id,
    source_table,
    event_type,
    record_id,
    payload,
    recorded_at
FROM audit.universal_cdc_ledger
WHERE event_type = 'BALANCE_UPDATED';

-- 3. Crear índice GIN para búsquedas JSONB
CREATE INDEX IF NOT EXISTS idx_ledger_payload_gin
ON audit.universal_cdc_ledger
USING GIN (payload);

-- 4. Crear índice BRIN para fechas del ledger
CREATE INDEX IF NOT EXISTS idx_ledger_recorded_brin
ON audit.universal_cdc_ledger
USING BRIN (recorded_at);

-- 5. Crear índice GIN para búsquedas de texto en español
CREATE INDEX IF NOT EXISTS idx_transactions_description_gin
ON core.transactions
USING GIN (
    to_tsvector('spanish', COALESCE(description, ''))
);

-- 6. Crear tabla auxiliar para períodos de revisión
CREATE TABLE IF NOT EXISTS audit.review_windows (
    window_id bigserial PRIMARY KEY,
    review_period tstzrange NOT NULL
);

INSERT INTO audit.review_windows(review_period)
SELECT tstzrange(
    '2026-09-01 00:00+00',
    '2026-10-01 00:00+00',
    '[)'
)
WHERE NOT EXISTS (
    SELECT 1 FROM audit.review_windows
);

-- 7. Crear índice GiST para los períodos
CREATE INDEX IF NOT EXISTS idx_review_windows_gist
ON audit.review_windows
USING GIST (review_period);

-- 8. Búsqueda JSONB: evento con nuevo balance
SELECT
    event_id,
    event_type,
    payload,
    recorded_at
FROM audit.universal_cdc_ledger
WHERE event_type = 'BALANCE_UPDATED'
  AND payload @> '{"new_balance": 1}'::jsonb;

-- 9. Búsqueda temporal en el ledger
SELECT
    event_id,
    event_type,
    recorded_at
FROM audit.universal_cdc_ledger
WHERE recorded_at >= CURRENT_TIMESTAMP - INTERVAL '30 days'
ORDER BY recorded_at DESC;

-- 10. Búsqueda textual de movimientos
SELECT
    transaction_id,
    description,
    tx_type,
    amount
FROM core.transactions
WHERE to_tsvector(
    'spanish',
    COALESCE(description, '')
) @@ plainto_tsquery('spanish', 'depósito');

-- 11. Búsqueda de un período de septiembre
SELECT
    window_id,
    review_period
FROM audit.review_windows
WHERE review_period @> TIMESTAMPTZ '2026-09-15 00:00+00';

-- 12. Comprobar que octubre no pertenece al período
SELECT
    window_id,
    review_period
FROM audit.review_windows
WHERE review_period @> TIMESTAMPTZ '2026-10-15 00:00+00';

-- 13. Examinar los planes de ejecución

EXPLAIN (ANALYZE, BUFFERS)
SELECT event_id, payload
FROM audit.universal_cdc_ledger
WHERE payload @> '{"new_balance": 1}'::jsonb;

EXPLAIN (ANALYZE, BUFFERS)
SELECT event_id, recorded_at
FROM audit.universal_cdc_ledger
WHERE recorded_at >= CURRENT_TIMESTAMP - INTERVAL '30 days';

EXPLAIN (ANALYZE, BUFFERS)
SELECT transaction_id, description
FROM core.transactions
WHERE to_tsvector(
    'spanish',
    COALESCE(description, '')
) @@ plainto_tsquery('spanish', 'depósito');

EXPLAIN (ANALYZE, BUFFERS)
SELECT window_id, review_period
FROM audit.review_windows
WHERE review_period @> TIMESTAMPTZ '2026-09-15 00:00+00';

-- 14. Refrescar la vista materializada
REFRESH MATERIALIZED VIEW CONCURRENTLY
analytics.mv_monthly_account_volume;

-- 15. Comprobar los totales de la vista materializada
SELECT
    SUM(tx_count) AS total_events,
    SUM(gross_volume) AS total_volume
FROM analytics.mv_monthly_account_volume;

-- 16. Comparar con la tabla de movimientos
SELECT
    COUNT(*) AS total_events,
    SUM(amount) AS total_volume
FROM core.transactions;
g