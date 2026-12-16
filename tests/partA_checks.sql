
\set ON_ERROR_STOP on
\pset footer off
BEGIN;
CREATE TEMP TABLE chk (n serial, name text, ok boolean);
GRANT ALL ON chk TO PUBLIC; GRANT USAGE ON SEQUENCE chk_n_seq TO PUBLIC;


INSERT INTO chk(name, ok) VALUES
 ('A1  >= 6 tables in public',
    (SELECT count(*) >= 6 FROM pg_tables WHERE schemaname = 'public')),
 ('A1  PK, FK, CHECK and UNIQUE constraints all used',
    (SELECT count(DISTINCT contype) FILTER (WHERE contype IN ('p','f','c','u')) = 4
       FROM pg_constraint c JOIN pg_namespace n ON n.oid = c.connamespace WHERE n.nspname = 'public')),
 ('A2  composite type used as a column',
    EXISTS (SELECT 1 FROM pg_attribute a JOIN pg_class c ON c.oid = a.attrelid
            JOIN pg_type t ON t.oid = a.atttypid
            WHERE c.relname = 'patient' AND t.typname = 'address_type')),
 ('A2  array columns (phones, allergies)',
    (SELECT count(*) = 2 FROM information_schema.columns
      WHERE table_name = 'patient' AND data_type = 'ARRAY')),
 ('A2  inheritance: doctor and nurse inherit staff',
    (SELECT count(*) = 2 FROM pg_inherits i JOIN pg_class p ON p.oid = i.inhparent WHERE p.relname = 'staff')),
 ('A3  >= 2 functions',
    (SELECT count(*) >= 2 FROM pg_proc WHERE proname IN ('get_patient_age','count_doctor_appointments') AND prokind = 'f')),
 ('A3  >= 1 trigger',
    (SELECT count(*) >= 1 FROM pg_trigger WHERE NOT tgisinternal)),
 ('A3  >= 1 procedure',
    (SELECT count(*) >= 1 FROM pg_proc WHERE proname IN ('book_appointment','cancel_appointment') AND prokind = 'p')),
 ('A5  view exists',
    EXISTS (SELECT 1 FROM pg_views WHERE viewname = 'v_upcoming_appointments')),
 ('A5  materialized view exists and is populated',
    EXISTS (SELECT 1 FROM pg_matviews WHERE matviewname = 'mv_doctor_stats' AND ispopulated)),
 ('A6  >= 3 roles',
    (SELECT count(*) = 3 FROM pg_roles WHERE rolname IN ('app_read','app_write','hospital_admin'))),
 ('A6  row-level security enabled on appointment',
    (SELECT relrowsecurity FROM pg_class WHERE relname = 'appointment')),
 ('A5  view is security_invoker (cannot bypass RLS)',
    (SELECT 'security_invoker=true' = ANY (reloptions) FROM pg_class WHERE relname = 'v_upcoming_appointments'));


DO $$
DECLARE v int; ok boolean := false;
BEGIN
    v := get_patient_age(1);
    INSERT INTO chk(name, ok) VALUES ('F1  get_patient_age(1) is a plausible age', v BETWEEN 30 AND 60);
    BEGIN PERFORM get_patient_age(-5);
    EXCEPTION WHEN raise_exception THEN ok := true; END;
    INSERT INTO chk(name, ok) VALUES ('F1  get_patient_age rejects an unknown patient', ok);
    INSERT INTO chk(name, ok) VALUES ('F2  count_doctor_appointments(1) >= 1', count_doctor_appointments(1) >= 1);
END $$;


DO $$
DECLARE ok boolean; v_id int; t timestamp := date_trunc('day', now()) + INTERVAL '40 days 9 hours';
BEGIN
    CALL book_appointment(2, 2, t, 'check');
    INSERT INTO chk(name, ok) VALUES ('P1  book_appointment books a free slot',
        EXISTS (SELECT 1 FROM appointment WHERE doctor_id = 2 AND appt_time = t AND status = 'booked'));

    ok := false;
    BEGIN CALL book_appointment(3, 2, t, 'dup');
    EXCEPTION WHEN raise_exception THEN ok := true; END;
    INSERT INTO chk(name, ok) VALUES ('P1  double booking of the same doctor+slot is refused', ok);

    ok := false;
    BEGIN INSERT INTO appointment(patient_id, doctor_id, appt_time) VALUES (3, 2, t);
    EXCEPTION WHEN unique_violation THEN ok := true; END;
    INSERT INTO chk(name, ok) VALUES ('P1  unique index refuses a direct duplicate INSERT (safety net)', ok);

    ok := false;
    BEGIN CALL book_appointment(3, 2, t + INTERVAL '15 minutes', 'off grid');
    EXCEPTION WHEN raise_exception THEN ok := true; END;
    INSERT INTO chk(name, ok) VALUES ('P1  off-grid time (not :00/:30) is refused', ok);

    ok := false;
    BEGIN CALL book_appointment(3, 2, now()::timestamp - INTERVAL '1 day', 'past');
    EXCEPTION WHEN raise_exception THEN ok := true; END;
    INSERT INTO chk(name, ok) VALUES ('P1  booking in the past is refused', ok);

    SELECT appt_id INTO v_id FROM appointment WHERE doctor_id = 2 AND appt_time = t AND status = 'booked';
    CALL cancel_appointment(v_id);
    CALL book_appointment(3, 2, t, 'rebook after cancel');
    INSERT INTO chk(name, ok) VALUES ('P2  cancelling frees the slot for a new booking',
        EXISTS (SELECT 1 FROM appointment WHERE doctor_id = 2 AND appt_time = t AND patient_id = 3 AND status = 'booked'));
END $$;


DO $$
DECLARE s0 int; s1 int; ok boolean; a int; b int;
BEGIN
    -- audit trigger
    INSERT INTO chk(name, ok) VALUES ('T1  audit trigger logged the bookings (INSERT)',
        EXISTS (SELECT 1 FROM audit_log WHERE table_name = 'appointment' AND action = 'INSERT'));
    INSERT INTO chk(name, ok) VALUES ('T1  audit trigger logged the cancellation (UPDATE)',
        EXISTS (SELECT 1 FROM audit_log WHERE table_name = 'appointment' AND action = 'UPDATE'));
    INSERT INTO chk(name, ok) VALUES ('T1  audit records the login role (session_user), not the function owner',
        NOT EXISTS (SELECT 1 FROM audit_log WHERE changed_by <> session_user));

    
    SELECT stock INTO s0 FROM medication WHERE med_id = 3;
    INSERT INTO prescription(appt_id, med_id, dosage, quantity) VALUES (1, 3, 'x', 5);
    SELECT stock INTO s1 FROM medication WHERE med_id = 3;
    INSERT INTO chk(name, ok) VALUES ('T2  prescription decreases the stock', s1 = s0 - 5);

    ok := false;
    BEGIN INSERT INTO prescription(appt_id, med_id, dosage, quantity) VALUES (1, 3, 'x', s1 + 1);
    EXCEPTION WHEN raise_exception THEN ok := true; END;
    INSERT INTO chk(name, ok) VALUES ('T2  prescription above the stock is refused', ok);

    UPDATE prescription SET quantity = 8 WHERE presc_id = (SELECT max(presc_id) FROM prescription);
    INSERT INTO chk(name, ok) VALUES ('T2  updating the quantity applies the difference',
        (SELECT stock FROM medication WHERE med_id = 3) = s0 - 8);

    DELETE FROM prescription WHERE presc_id = (SELECT max(presc_id) FROM prescription);
    INSERT INTO chk(name, ok) VALUES ('T2  deleting a prescription gives the stock back',
        (SELECT stock FROM medication WHERE med_id = 3) = s0);


    ok := false;
    BEGIN INSERT INTO doctor(staff_id, full_name, specialty, dept_id)
          VALUES ((SELECT min(staff_id) FROM nurse), 'Dup', 'x', 1);
    EXCEPTION WHEN unique_violation THEN ok := true; END;
    INSERT INTO chk(name, ok) VALUES ('T3  staff_id cannot be reused across doctor and nurse', ok);
END $$;


DO $$
DECLARE n int; d int; ok boolean; v_ok boolean;
BEGIN
    
    SET LOCAL ROLE app_read;
    SELECT count(*) INTO n FROM appointment;
    PERFORM set_config('app.doctor_id', '1', true);
    SELECT count(*), count(DISTINCT doctor_id) INTO n, d FROM appointment;
    RESET ROLE;
    INSERT INTO chk(name, ok) VALUES ('S1  RLS: app_read with doctor_id=1 sees only that doctor (rows>0, doctors=1)', n > 0 AND d = 1);

    SET LOCAL ROLE app_read;
    SELECT count(DISTINCT doctor) INTO d FROM v_upcoming_appointments;
    RESET ROLE;
    INSERT INTO chk(name, ok) VALUES ('S1  RLS also applies through the view v_upcoming_appointments (exactly 1 doctor visible)', d = 1);

    PERFORM set_config('app.doctor_id', '', true);
    SET LOCAL ROLE app_read;
    SELECT count(*) INTO n FROM appointment;
    RESET ROLE;
    INSERT INTO chk(name, ok) VALUES ('S1  RLS: app_read with no doctor declared sees nothing', n = 0);

    
    ok := false;
    SET LOCAL ROLE app_read;
    BEGIN PERFORM national_id FROM patient LIMIT 1;
    EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    PERFORM full_name FROM patient LIMIT 1;           
    RESET ROLE;
    INSERT INTO chk(name, ok) VALUES ('S2  app_read cannot read patient.national_id, but can read full_name', ok);

    ok := false;
    SET LOCAL ROLE app_read;
    BEGIN PERFORM phone FROM doctor LIMIT 1;
    EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    RESET ROLE;
    INSERT INTO chk(name, ok) VALUES ('S2  app_read cannot read staff phone numbers', ok);

    
    ok := false;
    SET LOCAL ROLE app_read;
    BEGIN INSERT INTO patient(full_name, birth_date, gender) VALUES ('x', '2000-01-01', 'M');
    EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    RESET ROLE;
    INSERT INTO chk(name, ok) VALUES ('S3  app_read cannot write', ok);

    ok := false;
    SET LOCAL ROLE app_read;
    BEGIN PERFORM 1 FROM audit_log;
    EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    RESET ROLE;
    INSERT INTO chk(name, ok) VALUES ('S3  app_read cannot read audit_log', ok);

    
    SET LOCAL ROLE app_write;
    CALL book_appointment(4, 3, (date_trunc('day', now()) + INTERVAL '41 days 10 hours')::timestamp, 'by app_write');
    PERFORM national_id FROM patient LIMIT 1;           
    ok := false;
    BEGIN DELETE FROM appointment;
    EXCEPTION WHEN insufficient_privilege THEN ok := true; END;
    v_ok := false;
    BEGIN UPDATE medication SET stock = 1;
    EXCEPTION WHEN insufficient_privilege THEN v_ok := true; END;
    RESET ROLE;
    INSERT INTO chk(name, ok) VALUES ('S3  app_write books via the procedure and reads patients', true);
    INSERT INTO chk(name, ok) VALUES ('S3  app_write cannot DELETE appointments', ok);
    INSERT INTO chk(name, ok) VALUES ('S3  app_write cannot UPDATE medication directly', v_ok);

   
    CREATE ROLE tmp_audit_user LOGIN IN ROLE app_write;
    SET LOCAL SESSION AUTHORIZATION tmp_audit_user;
    CALL book_appointment(5, 3, (date_trunc('day', now()) + INTERVAL '42 days 10 hours')::timestamp, 'audit who');
    RESET SESSION AUTHORIZATION;
    INSERT INTO chk(name, ok) VALUES ('T1  audit_log.changed_by = the real login user (tmp_audit_user)',
        EXISTS (SELECT 1 FROM audit_log WHERE changed_by = 'tmp_audit_user' AND action = 'INSERT'));
END $$;

SELECT n AS "#", CASE WHEN ok THEN 'PASS' ELSE 'FAIL' END AS result, name FROM chk ORDER BY n;
SELECT count(*) FILTER (WHERE ok) AS passed, count(*) FILTER (WHERE NOT ok) AS failed FROM chk;

DO $$ BEGIN
    IF EXISTS (SELECT 1 FROM chk WHERE NOT ok) THEN RAISE EXCEPTION 'Some checks FAILED'; END IF;
END $$;
ROLLBACK;
