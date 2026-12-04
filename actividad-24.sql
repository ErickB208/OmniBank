
CREATE SCHEMA IF NOT EXISTS audit;
CREATE TABLE IF NOT EXISTS audit.universal_cdc_ledger (
 event_id bigserial PRIMARY KEY,
 source_table text NOT NULL,
 event_type text NOT NULL,
 record_id uuid NOT NULL,
 payload jsonb NOT NULL,
 recorded_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE OR REPLACE FUNCTION audit.fn_log_account_balance() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
BEGIN
 IF NEW.balance IS DISTINCT FROM OLD.balance THEN
   INSERT INTO audit.universal_cdc_ledger(source_table,event_type,record_id,payload)
   VALUES('core.accounts','BALANCE_UPDATED',NEW.account_id,
          jsonb_build_object('old_balance',OLD.balance,'new_balance',NEW.balance));
 END IF;
 RETURN NEW;
END; $$;
CREATE TRIGGER trg_log_account_balance AFTER UPDATE OF balance ON core.accounts
FOR EACH ROW EXECUTE FUNCTION audit.fn_log_account_balance();
SELECT a.account_number,a.balance AS before_balance,
       (SELECT COUNT(*) FROM audit.universal_cdc_ledger l
        WHERE l.record_id=a.account_id AND l.event_type='BALANCE_UPDATED') AS before_events
FROM core.accounts a WHERE a.account_number='ACCT-3001';
-- Ajuste reproducible que deja un evento para la búsqueda del día 26.
UPDATE core.accounts SET balance=balance+1,updated_at=CURRENT_TIMESTAMP
WHERE account_number='ACCT-3001' AND balance=0;
SELECT event_id,event_type,record_id,payload,recorded_at
FROM audit.universal_cdc_ledger
WHERE event_type='BALANCE_UPDATED' ORDER BY event_id;
-- Una asignación sin cambio no debe generar otro evento.
UPDATE core.accounts SET balance=balance WHERE account_number='ACCT-3001';
SELECT COUNT(*) AS balance_events_after_noop
FROM audit.universal_cdc_ledger WHERE event_type='BALANCE_UPDATED';