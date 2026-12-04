
-- 11. Verificar nuevamente los movimientos
SELECT
    transaction_id,
    account_id,
    tx_timestamp,
    tx_type,
    amount
FROM core.transactions
WHERE account_id = (
    SELECT account_id
    FROM core.accounts
    WHERE account_number = 'ACCT-1001'
)
AND tx_timestamp >= TIMESTAMP '2026-09-01'
ORDER BY tx_timestamp DESC;

-- 12. Verificar nuevamente las cuentas activas de John
SELECT
    account_id,
    account_number,
    balance
FROM core.accounts
WHERE customer_id = (
    SELECT customer_id
    FROM core.customers
    WHERE first_name = 'John'
)
AND is_active = true;
g