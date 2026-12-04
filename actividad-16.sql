
-- 1. Comprobar eventos iniciales
SELECT COUNT(*) AS eventos_iniciales
FROM transactions;

-- 2. Insertar movimientos históricos sin duplicarlos
INSERT INTO transactions
(transaction_id, account_id, tx_type, amount, tx_timestamp, description)
VALUES
('10000000-0000-0000-0000-000000000005',
 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
 'WITHDRAWAL', 75, '2026-10-01 10:00:00+00',
 'Retiro histórico de octubre'),
('10000000-0000-0000-0000-000000000006',
 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
 'DEPOSIT', 125, '2026-10-02 10:00:00+00',
 'Depósito histórico de octubre')
ON CONFLICT (transaction_id) DO NOTHING;

-- 3. Comprobar eventos después de la carga
SELECT COUNT(*) AS total_eventos
FROM transactions;

-- 4. Ranking y cuantiles por cuenta
WITH volumen AS (
    SELECT
        a.account_id,
        a.currency,
        COALESCE(SUM(t.amount), 0) AS total_volumen
    FROM accounts a
    LEFT JOIN transactions t ON a.account_id = t.account_id
    GROUP BY a.account_id, a.currency
)
SELECT *,
    DENSE_RANK() OVER (
        PARTITION BY currency ORDER BY total_volumen DESC
    ) AS ranking,
    NTILE(4) OVER (
        PARTITION BY currency ORDER BY total_volumen DESC
    ) AS cuartil
FROM volumen
ORDER BY currency, total_volumen DESC;

-- 5. Comparar movimientos anteriores y siguientes
SELECT
    account_id,
    tx_timestamp,
    amount,
    LAG(amount) OVER (
        PARTITION BY account_id
        ORDER BY tx_timestamp, transaction_id
    ) AS movimiento_anterior,
    LEAD(amount) OVER (
        PARTITION BY account_id
        ORDER BY tx_timestamp, transaction_id
    ) AS movimiento_siguiente
FROM transactions
ORDER BY account_id, tx_timestamp, transaction_id;
