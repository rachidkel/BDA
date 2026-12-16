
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
        INSERT INTO audit_log (table_name, action, row_id, changed_by)
        VALUES ('appointment', 'DELETE', OLD.appt_id, session_user);
        RETURN OLD;
    ELSE
        INSERT INTO audit_log (table_name, action, row_id, changed_by)
        VALUES ('appointment', TG_OP, NEW.appt_id, session_user);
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
    IF TG_OP = 'INSERT' THEN
        UPDATE medication
        SET stock = stock - NEW.quantity
        WHERE med_id = NEW.med_id
          AND stock >= NEW.quantity;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Not enough stock for medication %', NEW.med_id;
        END IF;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        UPDATE medication SET stock = stock + OLD.quantity WHERE med_id = OLD.med_id;
        RETURN OLD;

    ELSE  
        IF NEW.med_id = OLD.med_id THEN
            UPDATE medication
            SET stock = stock - (NEW.quantity - OLD.quantity)
            WHERE med_id = NEW.med_id
              AND stock >= (NEW.quantity - OLD.quantity);
            IF NOT FOUND THEN
                RAISE EXCEPTION 'Not enough stock for medication %', NEW.med_id;
            END IF;
        ELSE
            UPDATE medication SET stock = stock + OLD.quantity WHERE med_id = OLD.med_id;
            UPDATE medication
            SET stock = stock - NEW.quantity
            WHERE med_id = NEW.med_id
              AND stock >= NEW.quantity;
            IF NOT FOUND THEN
                RAISE EXCEPTION 'Not enough stock for medication %', NEW.med_id;
            END IF;
        END IF;
        RETURN NEW;
    END IF;
END;
$$;

DROP TRIGGER IF EXISTS trg_update_stock ON prescription;
CREATE TRIGGER trg_update_stock
BEFORE INSERT OR UPDATE OF med_id, quantity OR DELETE ON prescription
FOR EACH ROW
EXECUTE FUNCTION fn_update_stock();



CREATE OR REPLACE FUNCTION fn_check_staff_id()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM staff WHERE staff_id = NEW.staff_id) THEN
        RAISE EXCEPTION 'staff_id % is already used by another staff member', NEW.staff_id
            USING ERRCODE = 'unique_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_doctor_staff_id ON doctor;
CREATE TRIGGER trg_doctor_staff_id BEFORE INSERT ON doctor
FOR EACH ROW EXECUTE FUNCTION fn_check_staff_id();

DROP TRIGGER IF EXISTS trg_nurse_staff_id ON nurse;
CREATE TRIGGER trg_nurse_staff_id BEFORE INSERT ON nurse
FOR EACH ROW EXECUTE FUNCTION fn_check_staff_id();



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
    -- validation
    IF p_time <= LOCALTIMESTAMP THEN
        RAISE EXCEPTION 'Appointment time must be in the future';
    END IF;

    IF EXTRACT(second FROM p_time) <> 0
       OR EXTRACT(minute FROM p_time)::INT NOT IN (0, 30) THEN
        RAISE EXCEPTION 'Appointments start on the hour or the half hour (got %)', p_time;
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

    -- act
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
