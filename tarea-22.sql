CREATE OR REPLACE FUNCTION core.fn_account_tx_count(p_account_id uuid)
RETURNS bigint LANGUAGE plpgsql STABLE AS $$
DECLARE v_count bigint;
BEGIN
 SELECT COUNT(*) INTO v_count FROM core.transactions WHERE account_id=p_account_id;
 RETURN v_count;
END; $$;
SELECT core.fn_account_tx_count('dddddddd-dddd-dddd-dddd-dddddddddddd');
SELECT a.account_number,core.fn_account_tx_count(a.account_id) AS function_count,
       (SELECT COUNT(*) FROM core.transactions t WHERE t.account_id=a.account_id) AS direct_count
FROM core.accounts a WHERE a.account_number IN ('ACCT-3002','ACCT-1001')
ORDER BY a.account_number;