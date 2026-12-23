-- Successful maintenance transaction: select an open request, assign the
-- least-loaded active technician, update status, and add its log atomically.
BEGIN;

DO $$
DECLARE
    v_request_id BIGINT;
    v_technician_id BIGINT;
BEGIN
    SELECT mr.request_id
      INTO v_request_id
      FROM university.maintenance_requests AS mr
     WHERE mr.status = 'OPEN'
     ORDER BY mr.created_at, mr.request_id
      LIMIT 1
      FOR UPDATE SKIP LOCKED;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No open maintenance request is available'
            USING ERRCODE = 'P0001';
    END IF;

    SELECT u.user_id
      INTO v_technician_id
      FROM university.users AS u
      JOIN university.roles AS role ON role.role_id = u.role_id
     WHERE role.role_name = 'TECHNICIAN'
       AND u.account_status = 'ACTIVE'
     ORDER BY (
         SELECT COUNT(*)
         FROM university.maintenance_requests AS assigned
         WHERE assigned.assigned_to = u.user_id
           AND assigned.status = 'IN_PROGRESS'
     ), u.user_id
     LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'No active technician is available'
            USING ERRCODE = 'P0001';
    END IF;

    UPDATE university.maintenance_requests
       SET assigned_to = v_technician_id,
           status = 'IN_PROGRESS'
     WHERE request_id = v_request_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Selected maintenance request disappeared'
            USING ERRCODE = 'P0001';
    END IF;

    INSERT INTO university.maintenance_logs (
        request_id, technician_id, action_description
    )
    VALUES (
        v_request_id,
        v_technician_id,
        'Technician assignment and work start recorded in one transaction.'
    );
END;
$$;

COMMIT;

-- Failure scenario: the request update and assignment occur inside a
-- subtransaction. The intentionally invalid technician FK on the log insert
-- aborts that subtransaction, rolling the request changes back as well.
BEGIN;

DO $$
DECLARE
    v_request_id BIGINT;
    v_technician_id BIGINT;
    v_original_status VARCHAR(30);
    v_original_assignee BIGINT;
    v_after_status VARCHAR(30);
    v_after_assignee BIGINT;
    v_failure_seen BOOLEAN := FALSE;
    v_constraint_name TEXT;
BEGIN
    SELECT mr.request_id, mr.status, mr.assigned_to
      INTO v_request_id, v_original_status, v_original_assignee
      FROM university.maintenance_requests AS mr
     WHERE mr.status = 'OPEN'
     ORDER BY mr.created_at, mr.request_id
      LIMIT 1
      FOR UPDATE SKIP LOCKED;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Rollback demonstration requires an open request'
            USING ERRCODE = 'P0001';
    END IF;

    SELECT u.user_id
      INTO v_technician_id
      FROM university.users AS u
      JOIN university.roles AS role ON role.role_id = u.role_id
     WHERE role.role_name = 'TECHNICIAN'
       AND u.account_status = 'ACTIVE'
     ORDER BY u.user_id
     LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Rollback demonstration requires an active technician'
            USING ERRCODE = 'P0001';
    END IF;

    BEGIN
        UPDATE university.maintenance_requests
           SET assigned_to = v_technician_id,
               status = 'IN_PROGRESS'
         WHERE request_id = v_request_id;

        INSERT INTO university.maintenance_logs (
            request_id, technician_id, action_description
        )
        VALUES (
            v_request_id,
            999999999,
            'This log must fail its technician foreign key.'
        );
    EXCEPTION
        WHEN foreign_key_violation THEN
            GET STACKED DIAGNOSTICS v_constraint_name = CONSTRAINT_NAME;
            IF v_constraint_name <> 'fk_logs_technicians' THEN
                RAISE;
            END IF;
            v_failure_seen := TRUE;
    END;

    IF NOT v_failure_seen THEN
        RAISE EXCEPTION 'Expected maintenance log foreign-key failure'
            USING ERRCODE = 'P0001';
    END IF;

    SELECT mr.status, mr.assigned_to
      INTO v_after_status, v_after_assignee
      FROM university.maintenance_requests AS mr
     WHERE mr.request_id = v_request_id;

    IF v_after_status IS DISTINCT FROM v_original_status
       OR v_after_assignee IS DISTINCT FROM v_original_assignee
       OR EXISTS (
           SELECT 1
           FROM university.maintenance_logs AS ml
           WHERE ml.request_id = v_request_id
             AND ml.action_description =
                 'This log must fail its technician foreign key.'
       ) THEN
        RAISE EXCEPTION 'Failed maintenance operation did not roll back all changes'
            USING ERRCODE = 'P0001';
    END IF;
END;
$$;

COMMIT;

SELECT 'maintenance success committed; failed log insert rolled back assignment and status' AS result;
