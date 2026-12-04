CREATE OR REPLACE FUNCTION core.fn_guard_transaction_mutation() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
 RAISE EXCEPTION 'transaction history is append only';
END; $$;
CREATE TRIGGER trg_guard_transaction_mutation
BEFORE UPDATE OR DELETE ON core.transactions
FOR EACH ROW EXECUTE FUNCTION core.fn_guard_transaction_mutation();

-- Prueba aislada del comportamiento esperado.
DO $$
BEGIN
 BEGIN
  UPDATE core.transactions SET amount=amount+1
  WHERE transaction_id='10000000-0000-0000-0000-000000000001';
  RAISE EXCEPTION 'UPDATE unexpectedly succeeded';
 EXCEPTION WHEN OTHERS THEN
  IF SQLERRM <> 'transaction history is append only' THEN RAISE; END IF;
 END;
 BEGIN
  DELETE FROM core.transactions
  WHERE transaction_id='10000000-0000-0000-0000-000000000001';
  RAISE EXCEPTION 'DELETE unexpectedly succeeded';
 EXCEPTION WHEN OTHERS THEN
  IF SQLERRM <> 'transaction history is append only' THEN RAISE; END IF;
 END;
 ASSERT (SELECT amount=150 FROM core.transactions
         WHERE transaction_id='10000000-0000-0000-0000-000000000001'), 'history changed';
END $$;
SELECT transaction_id,account_id,tx_type,amount
FROM core.transactions
WHERE transaction_id='10000000-0000-0000-0000-000000000001';
SELECT event_id,event_type,recorded_at,payload
FROM audit.universal_cdc_ledger
WHERE event_type='BALANCE_UPDATED' ORDER BY event_id;