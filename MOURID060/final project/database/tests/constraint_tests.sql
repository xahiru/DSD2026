-- Exercises invalid writes and the partial exclusion rule without leaving test rows.
DO $$
DECLARE
    v_user_id BIGINT;
    v_other_user_id BIGINT;
    v_room_id BIGINT;
    v_capacity INTEGER;
    v_building_id BIGINT;
    v_request_id BIGINT;
    v_reservation_id BIGINT;
    v_start_at TIMESTAMPTZ;
    v_end_at TIMESTAMPTZ;
    v_message TEXT;
    v_constraint TEXT;
    v_column TEXT;
BEGIN
    SELECT user_id INTO v_user_id
    FROM university.users
    WHERE email = 'student001@university.edu';
    SELECT user_id INTO v_other_user_id
    FROM university.users
    WHERE email = 'student002@university.edu';
    SELECT room_id, capacity INTO v_room_id, v_capacity
    FROM university.rooms
    WHERE room_code = 'R101';
    SELECT building_id INTO v_building_id
    FROM university.buildings
    ORDER BY building_id
    LIMIT 1;
    SELECT request_id INTO v_request_id
    FROM university.maintenance_requests
    ORDER BY request_id
    LIMIT 1;
    SELECT reservation_id INTO v_reservation_id
    FROM university.reservations
    ORDER BY reservation_id
    LIMIT 1;

    BEGIN
        INSERT INTO university.buildings (building_id, building_name, building_code)
        OVERRIDING SYSTEM VALUE
        VALUES (v_building_id, 'Duplicate primary key test', 'AUDIT-PK-DUP');
        RAISE EXCEPTION 'Expected duplicate primary key to fail';
    EXCEPTION
        WHEN unique_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'buildings_pkey' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.buildings (building_name, building_code)
        VALUES ('Duplicate unique value test',
                (SELECT building_code FROM university.buildings WHERE building_id = v_building_id));
        RAISE EXCEPTION 'Expected duplicate unique building_code to fail';
    EXCEPTION
        WHEN unique_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'buildings_building_code_key' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.buildings (building_name, building_code)
        VALUES (NULL, 'AUDIT-NOT-NULL-INSERT');
        RAISE EXCEPTION 'Expected required building_name to reject NULL';
    EXCEPTION
        WHEN not_null_violation THEN
            GET STACKED DIAGNOSTICS v_column = COLUMN_NAME;
            IF v_column <> 'building_name' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        UPDATE university.buildings
           SET building_name = NULL
         WHERE building_id = v_building_id;
        RAISE EXCEPTION 'Expected required building_name update to reject NULL';
    EXCEPTION
        WHEN not_null_violation THEN
            GET STACKED DIAGNOSTICS v_column = COLUMN_NAME;
            IF v_column <> 'building_name' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.floors (building_id, floor_number)
        VALUES (999999999, 999999);
        RAISE EXCEPTION 'Expected invalid floors.building_id foreign key to fail';
    EXCEPTION
        WHEN foreign_key_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'fk_floors_buildings' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.notifications (user_id, title, message)
        VALUES (999999999, 'Invalid FK test', 'Must fail on the user FK.');
        RAISE EXCEPTION 'Expected invalid notifications.user_id foreign key to fail';
    EXCEPTION
        WHEN foreign_key_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'fk_notifications_users' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.room_facilities (room_id, facility_id, quantity)
        VALUES (v_room_id, 999999999, 1);
        RAISE EXCEPTION 'Expected invalid room_facilities.facility_id foreign key to fail';
    EXCEPTION
        WHEN foreign_key_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'fk_room_facilities_facilities' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.maintenance_logs (request_id, technician_id, action_description)
        VALUES (v_request_id, 999999999, 'Invalid technician FK test');
        RAISE EXCEPTION 'Expected invalid maintenance_logs.technician_id foreign key to fail';
    EXCEPTION
        WHEN foreign_key_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'fk_logs_technicians' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        UPDATE university.rooms
           SET floor_id = 999999999
         WHERE room_id = v_room_id;
        RAISE EXCEPTION 'Expected invalid rooms.floor_id update to fail';
    EXCEPTION
        WHEN foreign_key_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'fk_rooms_floors' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        UPDATE university.maintenance_requests
           SET assigned_to = 999999999
         WHERE request_id = v_request_id;
        RAISE EXCEPTION 'Expected invalid maintenance assigned_to update to fail';
    EXCEPTION
        WHEN foreign_key_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'fk_maintenance_assigned_to' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        UPDATE university.reservations
           SET user_id = 999999999
         WHERE reservation_id = v_reservation_id;
        RAISE EXCEPTION 'Expected invalid reservation user_id update to fail';
    EXCEPTION
        WHEN foreign_key_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'fk_reservations_users' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        UPDATE university.users
           SET email = (SELECT email FROM university.users WHERE user_id <> v_user_id LIMIT 1)
         WHERE user_id = v_user_id;
        RAISE EXCEPTION 'Expected duplicate users.email update to fail';
    EXCEPTION
        WHEN unique_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'users_email_key' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.reservations (
            user_id, room_id, start_at, end_at, attendee_count, status
        )
        VALUES (
            v_user_id, v_room_id,
            TIMESTAMPTZ '2041-01-01 10:00:00+00',
            TIMESTAMPTZ '2041-01-01 11:00:00+00',
            v_capacity + 1, 'PENDING'
        );
        RAISE EXCEPTION 'Expected the room-capacity trigger to reject the insert';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_message = MESSAGE_TEXT;
            IF v_message NOT LIKE 'Attendee count % exceeds room capacity %' THEN
                RAISE;
            END IF;
    END;

    SELECT r.start_at, r.end_at
      INTO v_start_at, v_end_at
      FROM university.reservations AS r
     WHERE r.room_id = v_room_id
       AND r.status IN ('PENDING', 'CONFIRMED')
     ORDER BY r.start_at
     LIMIT 1;

    BEGIN
        INSERT INTO university.reservations (
            user_id, room_id, start_at, end_at, attendee_count, status
        )
        VALUES (v_other_user_id, v_room_id, v_start_at, v_end_at, 1, 'CONFIRMED');
        RAISE EXCEPTION 'Expected the exclusion constraint to reject the overlap';
    EXCEPTION
        WHEN exclusion_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'reservations_no_active_room_overlap' THEN
                RAISE;
            END IF;
    END;

    -- Cancelled/rejected reservations do not conflict with active bookings.
    INSERT INTO university.reservations (
        user_id, room_id, start_at, end_at, attendee_count, status
    )
    VALUES
        (v_other_user_id, v_room_id, v_start_at, v_end_at, 1, 'CANCELLED'),
        (v_other_user_id, v_room_id, v_start_at, v_end_at, 1, 'REJECTED');

    DELETE FROM university.reservations
    WHERE user_id = v_other_user_id
      AND room_id = v_room_id
      AND start_at = v_start_at
      AND status IN ('CANCELLED', 'REJECTED');

    BEGIN
        UPDATE university.rooms
           SET capacity = 1
         WHERE room_id = v_room_id;
        RAISE EXCEPTION 'Expected the room-capacity update trigger to reject reducing capacity';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_message = MESSAGE_TEXT;
            IF v_message NOT LIKE 'Room capacity cannot be reduced%' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        UPDATE university.rooms SET status = 'BROKEN' WHERE room_id = v_room_id;
        RAISE EXCEPTION 'Expected invalid room status to fail';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'chk_rooms_status' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        UPDATE university.rooms
           SET capacity = 0
         WHERE room_id = (
             SELECT room.room_id
             FROM university.rooms AS room
             WHERE NOT EXISTS (
                 SELECT 1
                 FROM university.reservations AS reservation
                 WHERE reservation.room_id = room.room_id
                   AND reservation.status IN ('PENDING', 'CONFIRMED')
             )
             ORDER BY room.room_id
             LIMIT 1
         );
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Constraint test requires a room without active reservations';
        END IF;
        RAISE EXCEPTION 'Expected non-positive room capacity to fail';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'chk_room_capacity' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.reservations (
            user_id, room_id, start_at, end_at, attendee_count, status
        )
        VALUES (
            v_user_id, v_room_id,
            TIMESTAMPTZ '2041-01-02 10:00:00+00',
            TIMESTAMPTZ '2041-01-02 11:00:00+00',
            0, 'PENDING'
        );
        RAISE EXCEPTION 'Expected non-positive attendee count to fail';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'chk_attendee_count' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.reservations (
            user_id, room_id, start_at, end_at, attendee_count, status
        )
        VALUES (
            v_user_id, v_room_id,
            TIMESTAMPTZ '2041-01-03 12:00:00+00',
            TIMESTAMPTZ '2041-01-03 11:00:00+00',
            1, 'PENDING'
        );
        RAISE EXCEPTION 'Expected invalid reservation time to fail';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'chk_reservation_time' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.reservations (
            user_id, room_id, start_at, end_at, attendee_count, status
        )
        VALUES (
            v_user_id, v_room_id,
            TIMESTAMPTZ '2041-01-04 10:00:00+00',
            TIMESTAMPTZ '2041-01-04 11:00:00+00',
            1, 'INVALID'
        );
        RAISE EXCEPTION 'Expected invalid reservation status to fail';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'chk_reservations_status' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        UPDATE university.users SET account_status = 'INVALID' WHERE user_id = v_user_id;
        RAISE EXCEPTION 'Expected invalid account status to fail';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'chk_users_account_status' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        UPDATE university.maintenance_requests
           SET status = 'INVALID'
         WHERE title = 'Demonstration request R101';
        RAISE EXCEPTION 'Expected invalid maintenance status to fail';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'chk_maintenance_status' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        UPDATE university.maintenance_requests
           SET priority = 'INVALID'
         WHERE title = 'Demonstration request R101';
        RAISE EXCEPTION 'Expected invalid maintenance priority to fail';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'chk_maintenance_priority' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.maintenance_logs (request_id, technician_id, action_description)
        VALUES (999999999, v_user_id, 'Foreign-key negative test');
        RAISE EXCEPTION 'Expected invalid maintenance request foreign key to fail';
    EXCEPTION
        WHEN foreign_key_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'fk_logs_requests' THEN
                RAISE;
            END IF;
    END;

    BEGIN
        INSERT INTO university.room_facilities (room_id, facility_id, quantity)
        SELECT v_room_id, facility_id, 0
        FROM university.facilities
        WHERE facility_name = 'WiFi'
        ON CONFLICT (room_id, facility_id) DO UPDATE SET quantity = 0;
        RAISE EXCEPTION 'Expected zero facility quantity to fail';
    EXCEPTION
        WHEN check_violation THEN
            GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
            IF v_constraint <> 'chk_facility_quantity' THEN
                RAISE;
            END IF;
    END;
END;
$$;

SELECT 'constraint negative and exception-path tests passed' AS result;
