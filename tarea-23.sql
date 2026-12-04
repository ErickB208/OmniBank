
-- 1. Crear el procedimiento para retirar dinero
CREATE OR REPLACE PROCEDURE core.prc_record_withdrawal(
    p_account_id uuid,
    p_amount numeric
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Validar que el importe sea positivo
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'El importe del retiro debe ser mayor que cero';
    END IF;

    -- Descontar únicamente si la cuenta está activa y tiene fondos
    UPDATE core.accounts
    SET balance = balance - p_amount
    WHERE account_id = p_account_id
      AND status = 'ACTIVE'
      AND balance >= p_amount;

    -- Rechazar si no se pudo actualizar la cuenta
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Cuenta inexistente, inactiva o fondos insuficientes';
    END IF;

    -- Registrar el retiro solamente si fue aceptado
    INSERT INTO core.transactions (
        account_id,
        tx_type,
        amount
    )
    VALUES (
        p_account_id,
        'WITHDRAWAL',
        p_amount
    );
END;
$$;

-- 2. Consultar saldo y movimientos antes de las pruebas
SELECT
    a.account_number,
    a.balance,
    COUNT(t.transaction_id) AS total_events
FROM core.accounts a
LEFT JOIN core.transactions t
    ON t.account_id = a.account_id
WHERE a.account_number = 'ACCT-1001'
GROUP BY a.account_id, a.account_number, a.balance;

-- 3. Prueba de retiro superior al saldo
-- Se espera un error por fondos insuficientes
BEGIN;

CALL core.prc_record_withdrawal(
    (SELECT account_id
     FROM core.accounts
     WHERE account_number = 'ACCT-1001'),
    100000
);

-- Si el CALL falla, ejecutar ROLLBACK en la sesión
ROLLBACK;

-- 4. Comprobar que el intento rechazado no dejó cambios
SELECT
    a.account_number,
    a.balance,
    COUNT(t.transaction_id) AS total_events
FROM core.accounts a
LEFT JOIN core.transactions t
    ON a.account_id = t.account_id
WHERE a.account_number = 'ACCT-1001'
GROUP BY a.account_id, a.account_number, a.balance;

-- 5. Prueba de retiro válido dentro de una transacción reversible
BEGIN;

CALL core.prc_record_withdrawal(
    (SELECT account_id
     FROM core.accounts
     WHERE account_number = 'ACCT-1001'),
    25
);

-- Comprobar el saldo y los movimientos dentro de la transacción
SELECT
    a.account_number,
    a.balance,
    COUNT(t.transaction_id) AS total_events,
    COUNT(t.transaction_id) FILTER (
        WHERE t.tx_type = 'WITHDRAWAL'
          AND t.amount = 25
    ) AS withdrawals_of_25
FROM core.accounts a
LEFT JOIN core.transactions t
    ON a.account_id = t.account_id
WHERE a.account_number = 'ACCT-1001'
GROUP BY a.account_id, a.account_number, a.balance;

-- Revertir la prueba válida
ROLLBACK;

-- 6. Verificar que los datos originales se restauraron
SELECT
    a.account_number,
    a.balance,
    COUNT(t.transaction_id) AS total_events
FROM core.accounts a
LEFT JOIN core.transactions t
    ON a.account_id = t.account_id
WHERE a.account_number = 'ACCT-1001'
GROUP BY a.account_id, a.account_number, a.balance;
