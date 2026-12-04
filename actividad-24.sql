
-- 1. Crear el esquema y la tabla de auditoría
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS audit.universal_cdc_ledger (
    event_id bigserial PRIMARY KEY,
    source_table text NOT NULL,
    event_type text NOT NULL,
    record_id uuid NOT NULL,
    payload jsonb NOT NULL,
    recorded_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 2. Crear la función de auditoría
CREATE OR REPLACE FUNCTION audit.fn_log_balance_change()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.balance IS DISTINCT FROM NEW.balance THEN
        INSERT INTO audit.universal_cdc_ledger (
            source_table,
            event_type,
            record_id,
            payload
        )
        VALUES (
            'core.accounts',
            'BALANCE_UPDATED',
            NEW.account_id,
            jsonb_build_object(
                'old_balance', OLD.balance,
                'new_balance', NEW.balance
            )
        );
    END IF;

    RETURN NEW;
END;
$$;

-- 3. Crear el trigger AFTER UPDATE
DROP TRIGGER IF EXISTS trg_balance_change_audit
ON core.accounts;

CREATE TRIGGER trg_balance_change_audit
AFTER UPDATE ON core.accounts
FOR EACH ROW
EXECUTE FUNCTION audit.fn_log_balance_change();

-- 4. Comprobar el saldo inicial de ACCT-3001
SELECT account_id, account_number, balance
FROM core.accounts
WHERE account_number = 'ACCT-3001';

-- 5. Comprobar que todavía no existe un evento de balance
SELECT *
FROM audit.universal_cdc_ledger
WHERE record_id = (
    SELECT account_id
    FROM core.accounts
    WHERE account_number = 'ACCT-3001'
)
AND event_type = 'BALANCE_UPDATED';

-- 6. Actualizar el balance una sola vez
UPDATE core.accounts
SET balance = 1
WHERE account_number = 'ACCT-3001'
  AND balance = 0;

-- 7. Consultar el evento generado por el trigger
SELECT
    event_id,
    source_table,
    event_type,
    record_id,
    payload,
    payload->>'old_balance' AS old_balance,
    payload->>'new_balance' AS new_balance,
    recorded_at
FROM audit.universal_cdc_ledger
WHERE record_id = (
    SELECT account_id
    FROM core.accounts
    WHERE account_number = 'ACCT-3001'
)
AND event_type = 'BALANCE_UPDATED';

-- 8. Comprobar que asignar el mismo balance no genera otro evento
UPDATE core.accounts
SET balance = 1
WHERE account_number = 'ACCT-3001';

-- 9. Verificar que continúa existiendo un solo evento
SELECT COUNT(*) AS total_audit_events
FROM audit.universal_cdc_ledger
WHERE record_id = (
    SELECT account_id
    FROM core.accounts
    WHERE account_number = 'ACCT-3001'
)
AND event_type = 'BALANCE_UPDATED';
