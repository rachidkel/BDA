
CREATE OR REPLACE FUNCTION get_patient_age(p_patient_id INT)
RETURNS INT
LANGUAGE plpgsql STABLE
AS $$
DECLARE
    v_birth DATE;
BEGIN
    SELECT birth_date INTO v_birth
    FROM patient
    WHERE patient_id = p_patient_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Patient % does not exist', p_patient_id;
    END IF;

    RETURN date_part('year', age(v_birth))::INT;
END;
$$;



CREATE OR REPLACE FUNCTION count_doctor_appointments(p_doctor_id INT)
RETURNS INT
LANGUAGE plpgsql STABLE
AS $$
DECLARE
    v_count INT;
BEGIN
    PERFORM 1 FROM doctor WHERE staff_id = p_doctor_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Doctor % does not exist', p_doctor_id;
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM appointment
    WHERE doctor_id = p_doctor_id
      AND status <> 'cancelled';

    RETURN v_count;
END;
$$;



CREATE OR REPLACE FUNCTION fn_audit_appointment()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        INSERT INTO audit_log (table_name, action, row_id)
        VALUES ('appointment', 'DELETE', OLD.appt_id);
        RETURN OLD;
    ELSE
        INSERT INTO audit_log (table_name, action, row_id)
        VALUES ('appointment', TG_OP, NEW.appt_id);
        RETURN NEW;
    END IF;
END;
$$;

DROP TRIGGER IF EXISTS trg_audit_appointment ON appointment;
CREATE TRIGGER trg_audit_appointment
AFTER INSERT OR UPDATE OR DELETE ON appointment
FOR EACH ROW
EXECUTE FUNCTION fn_audit_appointment();



CREATE OR REPLACE FUNCTION fn_update_stock()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    UPDATE medication
    SET stock = stock - NEW.quantity
    WHERE med_id = NEW.med_id
      AND stock >= NEW.quantity;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Not enough stock for medication %', NEW.med_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_update_stock ON prescription;
CREATE TRIGGER trg_update_stock
BEFORE INSERT ON prescription
FOR EACH ROW
EXECUTE FUNCTION fn_update_stock();



CREATE OR REPLACE PROCEDURE book_appointment(
    p_patient_id INT,
    p_doctor_id  INT,
    p_time       TIMESTAMP,
    p_reason     TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    
    IF p_time <= LOCALTIMESTAMP THEN
        RAISE EXCEPTION 'Appointment time must be in the future';
    END IF;

    PERFORM 1 FROM patient WHERE patient_id = p_patient_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Patient % does not exist', p_patient_id;
    END IF;

    
    PERFORM 1 FROM doctor WHERE staff_id = p_doctor_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Doctor % does not exist', p_doctor_id;
    END IF;

    
    PERFORM 1 FROM appointment
    WHERE doctor_id = p_doctor_id
      AND appt_time = p_time
      AND status <> 'cancelled';
    IF FOUND THEN
        RAISE EXCEPTION 'Doctor % is already booked at %', p_doctor_id, p_time;
    END IF;

    INSERT INTO appointment (patient_id, doctor_id, appt_time, reason)
    VALUES (p_patient_id, p_doctor_id, p_time, p_reason);

    RAISE NOTICE 'Appointment booked for patient % with doctor % at %',
                 p_patient_id, p_doctor_id, p_time;
END;
$$;



CREATE OR REPLACE PROCEDURE cancel_appointment(p_appt_id INT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    UPDATE appointment
    SET status = 'cancelled'
    WHERE appt_id = p_appt_id
      AND status = 'booked';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Appointment % not found or not in booked status', p_appt_id;
    END IF;

    RAISE NOTICE 'Appointment % cancelled', p_appt_id;
END;
$$;