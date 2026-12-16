

DROP TABLE IF EXISTS audit_log, prescription, appointment, medication,
                     patient, nurse, doctor, staff, department CASCADE;
DROP TYPE  IF EXISTS address_type CASCADE;

CREATE TYPE address_type AS (
    street TEXT,
    city   TEXT,
    zip    TEXT
);


CREATE TABLE department (
    dept_id SERIAL PRIMARY KEY,
    name    VARCHAR(80) NOT NULL UNIQUE
);


CREATE TABLE staff (
    staff_id  SERIAL PRIMARY KEY,
    full_name TEXT NOT NULL,
    phone     VARCHAR(20),
    hired_on  DATE NOT NULL DEFAULT CURRENT_DATE CHECK (hired_on <= CURRENT_DATE),
    address   address_type
);

CREATE TABLE doctor (
    specialty TEXT NOT NULL,
    dept_id   INT  NOT NULL REFERENCES department(dept_id),
    PRIMARY KEY (staff_id)
) INHERITS (staff);


CREATE TABLE nurse (
    shift   VARCHAR(5) NOT NULL CHECK (shift IN ('day', 'night')),
    dept_id INT NOT NULL REFERENCES department(dept_id),
    PRIMARY KEY (staff_id)
) INHERITS (staff);


CREATE TABLE patient (
    patient_id  SERIAL PRIMARY KEY,
    full_name   TEXT NOT NULL,
    national_id VARCHAR(18) UNIQUE,
    birth_date  DATE NOT NULL CHECK (birth_date <= CURRENT_DATE),
    gender      CHAR(1) NOT NULL CHECK (gender IN ('M', 'F')),
    address     address_type,
    phones      TEXT[] NOT NULL DEFAULT '{}',  
    allergies   TEXT[] NOT NULL DEFAULT '{}'    
);


CREATE TABLE appointment (
    appt_id    SERIAL PRIMARY KEY,
    patient_id INT  NOT NULL REFERENCES patient(patient_id),
    doctor_id  INT  NOT NULL REFERENCES doctor(staff_id),
    appt_time  TIMESTAMP NOT NULL,
    reason     TEXT,
    status     VARCHAR(10) NOT NULL DEFAULT 'booked'
               CHECK (status IN ('booked', 'done', 'cancelled')),
    CONSTRAINT appointment_slot_grid
        CHECK (EXTRACT(minute FROM appt_time)::int IN (0, 30)
               AND EXTRACT(second FROM appt_time) = 0)
);

CREATE UNIQUE INDEX uq_doctor_slot
    ON appointment (doctor_id, appt_time)
    WHERE status <> 'cancelled';

CREATE TABLE medication (
    med_id SERIAL PRIMARY KEY,
    name   VARCHAR(80) NOT NULL UNIQUE,
    stock  INT NOT NULL DEFAULT 0 CHECK (stock >= 0)
);


CREATE TABLE prescription (
    presc_id SERIAL PRIMARY KEY,
    appt_id  INT NOT NULL REFERENCES appointment(appt_id),
    med_id   INT NOT NULL REFERENCES medication(med_id),
    dosage   TEXT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0)
);


CREATE TABLE audit_log (
    log_id     SERIAL PRIMARY KEY,
    table_name TEXT NOT NULL,
    action     TEXT NOT NULL,
    row_id     INT,
    changed_by TEXT NOT NULL DEFAULT current_user,
    changed_at TIMESTAMP NOT NULL DEFAULT now()
);


INSERT INTO department (name) VALUES
    ('Cardiology'), ('Pediatrics'), ('Emergency');

INSERT INTO doctor (full_name, phone, hired_on, address, specialty, dept_id) VALUES
    ('Dr. Karim Benali',  '0550111111', '2015-03-01', ROW('12 Rue Didouche', 'Constantine', '25000')::address_type, 'Cardiologist', 1),
    ('Dr. Amina Haddad',  '0550222222', '2018-09-15', ROW('5 Rue Larbi',     'Constantine', '25000')::address_type, 'Pediatrician', 2),
    ('Dr. Yacine Messaoud','0550333333','2020-01-10', ROW('8 Cite Zouaghi',  'Constantine', '25000')::address_type, 'Emergency physician', 3);

INSERT INTO nurse (full_name, phone, hired_on, address, shift, dept_id) VALUES
    ('Nadia Boucif', '0660111111', '2019-05-20', ROW('3 Rue Abane', 'Constantine', '25000')::address_type, 'day',   1),
    ('Samir Khelifi','0660222222', '2021-11-02', ROW('9 Rue Kitouni','Constantine','25000')::address_type, 'night', 3);

INSERT INTO patient (full_name, national_id, birth_date, gender, address, phones, allergies) VALUES
    ('Ali Brahimi',   '100000000000001', '1985-04-12', 'M', ROW('1 Rue A', 'Constantine', '25000')::address_type, ARRAY['0770000001','0770000002'], ARRAY['penicillin']),
    ('Sara Mansouri', '100000000000002', '1992-08-30', 'F', ROW('2 Rue B', 'Constantine', '25000')::address_type, ARRAY['0770000003'],               ARRAY[]::TEXT[]),
    ('Omar Cherif',   '100000000000003', '2015-01-05', 'M', ROW('3 Rue C', 'Constantine', '25000')::address_type, ARRAY['0770000004'],               ARRAY['peanuts','dust']),
    ('Lina Zerrouki', '100000000000004', '1970-12-25', 'F', ROW('4 Rue D', 'Constantine', '25000')::address_type, ARRAY['0770000005'],               ARRAY['aspirin']),
    ('Walid Meziane', '100000000000005', '2000-06-18', 'M', ROW('5 Rue E', 'Constantine', '25000')::address_type, ARRAY[]::TEXT[],                    ARRAY[]::TEXT[]);


INSERT INTO medication (name, stock) VALUES
    ('Paracetamol', 180),
    ('Amoxicillin', 100),
    ('Ibuprofen',   150),
    ('Aspirin',      50);


INSERT INTO appointment (patient_id, doctor_id, appt_time, reason, status) VALUES
    (1, 1, CURRENT_DATE - INTERVAL '10 days' + INTERVAL '10 hours', 'Chest pain',  'done'),
    (3, 2, CURRENT_DATE - INTERVAL '5 days'  + INTERVAL '9 hours',  'Fever',       'done'),
    (2, 1, CURRENT_DATE + INTERVAL '1 day'   + INTERVAL '9 hours',  'Check-up',    'booked'),
    (4, 3, CURRENT_DATE + INTERVAL '2 days'  + INTERVAL '14 hours', 'Back pain',   'booked');

INSERT INTO prescription (appt_id, med_id, dosage, quantity) VALUES
    (1, 4, '1 per day', 30),
    (2, 1, '3 per day', 20);
