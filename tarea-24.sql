
-- 1. Crear la función que protege el historial
CREATE OR REPLACE FUNCTION audit.fn_prevent_transaction_changes()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION
        'Historial inmutable: no se permite % sobre core.transactions',
        TG_OP;
END;
$$;

-- 2. Crear el trigger de protección
DROP TRIGGER IF EXISTS trg_immutable_transactions
ON core.transactions;

CREATE TRIGGER trg_immutable_transactions
BEFORE UPDATE OR DELETE ON core.transactions
FOR EACH ROW
EXECUTE FUNCTION audit.fn_prevent_transaction_changes();

-- 3. Consultar el movimiento original
SELECT
    transaction_id,
    amount,
    tx_type,
    account_id
FROM core.transactions
WHERE transaction_id =
'10000000-0000-0000-0000-000000000001';

-- 4. Intentar modificar el movimiento
-- La excepción se captura para permitir continuar
DO $$
BEGIN
    UPDATE core.transactions
    SET amount = 999
    WHERE transaction_id =
    '10000000-0000-0000-0000-000000000001';

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'UPDATE rechazado: %', SQLERRM;
END;
$$;

-- 5. Comprobar que el movimiento sigue igual
SELECT
    transaction_id,
    amount,
    tx_type,
    account_id
FROM core.transactions
WHERE transaction_id =
'10000000-0000-0000-0000-000000000001';

-- 6. Intentar eliminar el mismo movimiento
DO $$
BEGIN
    DELETE FROM core.transactions
    WHERE transaction_id =
    '10000000-0000-0000-0000-000000000001';

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'DELETE rechazado: %', SQLERRM;
END;
$$;

-- 7. Comprobar nuevamente que el movimiento permanece
SELECT
    transaction_id,
    amount,
    tx_type,
    account_id
FROM core.transactions
WHERE transaction_id =
'10000000-0000-0000-0000-000000000001';

-- 8. Verificar el evento de auditoría de ACCT-3001
SELECT
    event_id,
    source_table,
    event_type,
    record_id,
    payload,
    recorded_at
FROM audit.universal_cdc_ledger
WHERE event_type = 'BALANCE_UPDATED'
  AND record_id = (
      SELECT account_id
      FROM core.accounts
      WHERE account_number = 'ACCT-3001'
  );
