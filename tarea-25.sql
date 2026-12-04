
-- 1. Crear índice parcial para retiros desde 50
CREATE INDEX IF NOT EXISTS idx_transactions_withdrawals
ON core.transactions (account_id, tx_timestamp DESC)
INCLUDE (transaction_id, amount)
WHERE tx_type = 'WITHDRAWAL'
  AND amount >= 50;

-- 2. Consultar los retiros de John
SELECT
    t.transaction_id,
    a.account_number,
    t.tx_timestamp,
    t.tx_type,
    t.amount
FROM core.transactions t
JOIN core.accounts a
    ON a.account_id = t.account_id
JOIN core.customers c
    ON c.customer_id = a.customer_id
WHERE c.first_name = 'John'
  AND t.tx_type = 'WITHDRAWAL'
  AND t.amount >= 50
ORDER BY t.tx_timestamp DESC;

-- 3. Analizar el plan de ejecución de los retiros
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    t.transaction_id,
    a.account_number,
    t.tx_timestamp,
    t.tx_type,
    t.amount
FROM core.transactions t
JOIN core.accounts a
    ON a.account_id = t.account_id
JOIN core.customers c
    ON c.customer_id = a.customer_id
WHERE c.first_name = 'John'
  AND t.tx_type = 'WITHDRAWAL'
  AND t.amount >= 50
ORDER BY t.tx_timestamp DESC;

-- 4. Crear índice parcial para cuentas activas
CREATE INDEX IF NOT EXISTS idx_accounts_active_lookup
ON core.accounts (customer_id, account_number)
INCLUDE (balance)
WHERE is_active = true;

-- 5. Buscar ACCT-1001 entre las cuentas activas
SELECT
    account_id,
    account_number,
    customer_id,
    balance,
    is_active
FROM core.accounts
WHERE account_number = 'ACCT-1001'
  AND is_active = true;

-- 6. Analizar el plan de ejecución de las cuentas activas
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    account_id,
    account_number,
    customer_id,
    balance,
    is_active
FROM core.accounts
WHERE account_number = 'ACCT-1001'
  AND is_active = true;

-- 7. Consultar los índices creados
SELECT
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'core'
  AND indexname IN (
      'idx_transactions_withdrawals',
      'idx_accounts_active_lookup'
  );
