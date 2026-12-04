
-- 1. Función escalar: importe con signo
CREATE OR REPLACE FUNCTION core.fn_signed_amount(
    p_type core.tipo_transaccion,
    p_amount numeric
)
RETURNS numeric
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
BEGIN
    IF p_amount < 0 THEN
        RAISE EXCEPTION 'El importe debe ser positivo';
    END IF;

    IF p_type = 'DEPOSIT' THEN
        RETURN p_amount;
    ELSIF p_type IN ('WITHDRAWAL', 'TRANSFER') THEN
        RETURN -p_amount;
    ELSE
        RAISE EXCEPTION 'Tipo de transacción no reconocido';
    END IF;
END;
$$;

-- 2. Comprobar la función escalar
SELECT
    core.fn_signed_amount('DEPOSIT', 25) AS deposit_result,
    core.fn_signed_amount('WITHDRAWAL', 5) AS withdrawal_result;

-- 3. Procedimiento para registrar depósitos
CREATE OR REPLACE PROCEDURE core.prc_record_deposit(
    p_account_id uuid,
    p_amount numeric
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'El depósito debe ser mayor que cero';
    END IF;

    -- Actualizar únicamente una cuenta activa
    UPDATE core.accounts
    SET balance = balance + p_amount
    WHERE account_id = p_account_id
      AND status = 'ACTIVE';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La cuenta no existe o no está activa';
    END IF;

    -- Registrar el movimiento
    INSERT INTO core.transactions (
        account_id,
        tx_type,
        amount
    )
    VALUES (
        p_account_id,
        'DEPOSIT',
        core.fn_signed_amount('DEPOSIT', p_amount)
    );
END;
$$;

-- 4. Consultar saldo y movimientos antes de la prueba
SELECT
    a.account_number,
    a.balance,
    COUNT(t.transaction_id) AS total_events
FROM core.accounts a
LEFT JOIN core.transactions t
    ON t.account_id = a.account_id
WHERE a.account_number = 'ACCT-1001'
GROUP BY a.account_id, a.account_number, a.balance;

-- 5. Prueba reversible del depósito
BEGIN;

CALL core.prc_record_deposit(
    (SELECT account_id
     FROM core.accounts
     WHERE account_number = 'ACCT-1001'),
    25
);

-- Comprobar saldo y cantidad de eventos dentro de la transacción
SELECT
    a.account_number,
    a.balance,
    COUNT(t.transaction_id) AS total_events,
    COUNT(t.transaction_id) FILTER (
        WHERE t.tx_type = 'DEPOSIT'
          AND t.amount = 25
    ) AS deposits_of_25
FROM core.accounts a
LEFT JOIN core.transactions t
    ON t.account_id = a.account_id
WHERE a.account_number = 'ACCT-1001'
GROUP BY a.account_id, a.account_number, a.balance;

-- Comprobar el evento registrado
SELECT
    t.transaction_id,
    t.account_id,
    t.tx_type,
    t.amount,
    t.tx_timestamp
FROM core.transactions t
JOIN core.accounts a
    ON a.account_id = t.account_id
WHERE a.account_number = 'ACCT-1001'
ORDER BY t.tx_timestamp DESC, t.transaction_id DESC
LIMIT 1;

-- Deshacer la prueba
ROLLBACK;

-- 6. Comprobar que se restauraron los datos originales
SELECT
    a.account_number,
    a.balance,
    COUNT(t.transaction_id) AS total_events
FROM core.accounts a
LEFT JOIN core.transactions t
    ON t.account_id = a.account_id
WHERE a.account_number = 'ACCT-1001'
GROUP BY a.account_id, a.account_number, a.balance;

