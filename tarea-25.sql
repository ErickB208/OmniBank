
CREATE INDEX IF NOT EXISTS idx_tx_withdrawal_50
ON core.transactions(account_id,tx_timestamp DESC)
WHERE tx_type='WITHDRAWAL' AND amount>=50;
CREATE INDEX IF NOT EXISTS idx_accounts_active_customer
ON core.accounts(customer_id) WHERE is_active;
SELECT transaction_id,amount FROM core.transactions
WHERE tx_type='WITHDRAWAL' AND amount>=50
  AND account_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
SELECT account_number FROM core.accounts
WHERE customer_id='11111111-1111-1111-1111-111111111111' AND is_active;
EXPLAIN (ANALYZE, BUFFERS)
SELECT transaction_id,amount FROM core.transactions
WHERE tx_type='WITHDRAWAL' AND amount>=50
  AND account_id='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
EXPLAIN (ANALYZE, BUFFERS)
SELECT account_number FROM core.accounts
WHERE customer_id='11111111-1111-1111-1111-111111111111' AND is_active;
