
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_read') THEN
        CREATE ROLE app_read NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_write') THEN
        CREATE ROLE app_write NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'hospital_admin') THEN
        CREATE ROLE hospital_admin NOLOGIN;
    END IF;
END
$$;


GRANT app_read TO app_write;


REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;

GRANT SELECT ON ALL TABLES IN SCHEMA public TO app_read;


GRANT INSERT, UPDATE ON patient, appointment, prescription TO app_write;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO app_write;


REVOKE SELECT ON audit_log FROM app_read;


GRANT ALL ON ALL TABLES    IN SCHEMA public TO hospital_admin;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO hospital_admin;


REVOKE EXECUTE ON PROCEDURE book_appointment(INT, INT, TIMESTAMP, TEXT) FROM PUBLIC;
REVOKE EXECUTE ON PROCEDURE cancel_appointment(INT)                     FROM PUBLIC;
GRANT  EXECUTE ON PROCEDURE book_appointment(INT, INT, TIMESTAMP, TEXT) TO app_write, hospital_admin;
GRANT  EXECUTE ON PROCEDURE cancel_appointment(INT)                     TO app_write, hospital_admin;


ALTER TABLE appointment ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS p_admin       ON appointment;
DROP POLICY IF EXISTS p_write       ON appointment;
DROP POLICY IF EXISTS p_doctor_read ON appointment;


CREATE POLICY p_admin ON appointment
    TO hospital_admin
    USING (true) WITH CHECK (true);

CREATE POLICY p_write ON appointment
    TO app_write
    USING (true) WITH CHECK (true);


CREATE POLICY p_doctor_read ON appointment
    FOR SELECT
    TO app_read
    USING (doctor_id = NULLIF(current_setting('app.doctor_id', true), '')::INT);

