\restrict 1SbvB922eQ8muBFZZf6wsFw0lEBaJHKfRF18WelErxji8Og5PGFizO9YtgWg3nr



SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;



CREATE SCHEMA hospital;


ALTER SCHEMA hospital OWNER TO student;


CREATE TYPE hospital.address_type AS (
	street character varying(150),
	city character varying(100),
	postal_code character varying(20)
);


ALTER TYPE hospital.address_type OWNER TO student;

SET default_tablespace = '';

SET default_table_access_method = heap;



CREATE TABLE hospital.appointment (
    appointment_id integer NOT NULL,
    patient_id integer NOT NULL,
    doctor_id integer NOT NULL,
    start_time timestamp without time zone NOT NULL,
    end_time timestamp without time zone NOT NULL,
    status character varying(20) DEFAULT 'Scheduled'::character varying,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT appointment_check CHECK ((end_time > start_time)),
    CONSTRAINT appointment_status_check CHECK (((status)::text = ANY ((ARRAY['Scheduled'::character varying, 'Confirmed'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE hospital.appointment OWNER TO student;


CREATE SEQUENCE hospital.appointment_appointment_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.appointment_appointment_id_seq OWNER TO student;



ALTER SEQUENCE hospital.appointment_appointment_id_seq OWNED BY hospital.appointment.appointment_id;




CREATE TABLE hospital.department (
    department_id integer NOT NULL,
    name character varying(100) NOT NULL,
    location character varying(150),
    description text
);


ALTER TABLE hospital.department OWNER TO student;



CREATE SEQUENCE hospital.department_department_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.department_department_id_seq OWNER TO student;



ALTER SEQUENCE hospital.department_department_id_seq OWNED BY hospital.department.department_id;




CREATE TABLE hospital.diagnosis (
    diagnosis_id integer NOT NULL,
    code character varying(30) NOT NULL,
    description text NOT NULL
);


ALTER TABLE hospital.diagnosis OWNER TO student;



CREATE SEQUENCE hospital.diagnosis_diagnosis_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.diagnosis_diagnosis_id_seq OWNER TO student;



ALTER SEQUENCE hospital.diagnosis_diagnosis_id_seq OWNED BY hospital.diagnosis.diagnosis_id;



CREATE TABLE hospital.doctor (
    doctor_id integer NOT NULL,
    department_id integer NOT NULL,
    first_name character varying(60) NOT NULL,
    last_name character varying(60) NOT NULL,
    specialty character varying(100) NOT NULL,
    phone character varying(20),
    email character varying(120)
);


ALTER TABLE hospital.doctor OWNER TO student;


CREATE TABLE hospital.doctor_availability (
    availability_id integer NOT NULL,
    doctor_id integer NOT NULL,
    day_of_week integer NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    CONSTRAINT doctor_availability_check CHECK ((start_time < end_time)),
    CONSTRAINT doctor_availability_day_of_week_check CHECK (((day_of_week >= 1) AND (day_of_week <= 7)))
);


ALTER TABLE hospital.doctor_availability OWNER TO student;


CREATE SEQUENCE hospital.doctor_availability_availability_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.doctor_availability_availability_id_seq OWNER TO student;



ALTER SEQUENCE hospital.doctor_availability_availability_id_seq OWNED BY hospital.doctor_availability.availability_id;



CREATE SEQUENCE hospital.doctor_doctor_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.doctor_doctor_id_seq OWNER TO student;



ALTER SEQUENCE hospital.doctor_doctor_id_seq OWNED BY hospital.doctor.doctor_id;


CREATE TABLE hospital.emergency_visit (
    emergency_id integer NOT NULL,
    visit_id integer NOT NULL,
    arrival_time timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    triage_level integer NOT NULL,
    referral_source character varying(100),
    CONSTRAINT emergency_visit_triage_level_check CHECK (((triage_level >= 1) AND (triage_level <= 5)))
);


ALTER TABLE hospital.emergency_visit OWNER TO student;


CREATE SEQUENCE hospital.emergency_visit_emergency_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.emergency_visit_emergency_id_seq OWNER TO student;



ALTER SEQUENCE hospital.emergency_visit_emergency_id_seq OWNED BY hospital.emergency_visit.emergency_id;




CREATE TABLE hospital.medical_record (
    record_id integer NOT NULL,
    patient_id integer NOT NULL,
    blood_group character varying(3),
    medical_history text,
    chronic_conditions text,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT medical_record_blood_group_check CHECK (((blood_group)::text = ANY ((ARRAY['A+'::character varying, 'A-'::character varying, 'B+'::character varying, 'B-'::character varying, 'AB+'::character varying, 'AB-'::character varying, 'O+'::character varying, 'O-'::character varying])::text[])))
);


ALTER TABLE hospital.medical_record OWNER TO student;



CREATE SEQUENCE hospital.medical_record_record_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.medical_record_record_id_seq OWNER TO student;



ALTER SEQUENCE hospital.medical_record_record_id_seq OWNED BY hospital.medical_record.record_id;



CREATE TABLE hospital.medication (
    medication_id integer NOT NULL,
    name character varying(120) NOT NULL,
    description text
);


ALTER TABLE hospital.medication OWNER TO student;



CREATE SEQUENCE hospital.medication_medication_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.medication_medication_id_seq OWNER TO student;



ALTER SEQUENCE hospital.medication_medication_id_seq OWNED BY hospital.medication.medication_id;



CREATE TABLE hospital.patient (
    patient_id integer NOT NULL,
    first_name character varying(60) NOT NULL,
    last_name character varying(60) NOT NULL,
    date_of_birth date NOT NULL,
    gender character varying(10),
    phone character varying(20) NOT NULL,
    email character varying(120),
    address hospital.address_type,
    allergies text[] DEFAULT '{}'::text[],
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT patient_date_of_birth_check CHECK ((date_of_birth <= CURRENT_DATE)),
    CONSTRAINT patient_gender_check CHECK (((gender)::text = ANY ((ARRAY['Male'::character varying, 'Female'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE hospital.patient OWNER TO student;


CREATE SEQUENCE hospital.patient_patient_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.patient_patient_id_seq OWNER TO student;


ALTER SEQUENCE hospital.patient_patient_id_seq OWNED BY hospital.patient.patient_id;



CREATE TABLE hospital.prescription (
    prescription_id integer NOT NULL,
    visit_id integer NOT NULL,
    prescription_date date DEFAULT CURRENT_DATE NOT NULL
);


ALTER TABLE hospital.prescription OWNER TO student;


CREATE TABLE hospital.prescription_item (
    item_id integer NOT NULL,
    prescription_id integer NOT NULL,
    medication_id integer NOT NULL,
    dosage character varying(100) NOT NULL,
    frequency character varying(100) NOT NULL,
    duration_days integer NOT NULL,
    CONSTRAINT prescription_item_duration_days_check CHECK ((duration_days > 0))
);


ALTER TABLE hospital.prescription_item OWNER TO student;



CREATE SEQUENCE hospital.prescription_item_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.prescription_item_item_id_seq OWNER TO student;


ALTER SEQUENCE hospital.prescription_item_item_id_seq OWNED BY hospital.prescription_item.item_id;


CREATE SEQUENCE hospital.prescription_prescription_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.prescription_prescription_id_seq OWNER TO student;


ALTER SEQUENCE hospital.prescription_prescription_id_seq OWNED BY hospital.prescription.prescription_id;




CREATE TABLE hospital.visit (
    visit_id integer NOT NULL,
    patient_id integer NOT NULL,
    doctor_id integer NOT NULL,
    appointment_id integer,
    visit_date timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    visit_type character varying(20) DEFAULT 'Regular'::character varying NOT NULL,
    notes text,
    CONSTRAINT visit_visit_type_check CHECK (((visit_type)::text = ANY ((ARRAY['Regular'::character varying, 'Emergency'::character varying])::text[])))
);


ALTER TABLE hospital.visit OWNER TO student;



CREATE TABLE hospital.visit_diagnosis (
    visit_id integer NOT NULL,
    diagnosis_id integer NOT NULL
);


ALTER TABLE hospital.visit_diagnosis OWNER TO student;


CREATE SEQUENCE hospital.visit_visit_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE hospital.visit_visit_id_seq OWNER TO student;


ALTER SEQUENCE hospital.visit_visit_id_seq OWNED BY hospital.visit.visit_id;


ALTER TABLE ONLY hospital.appointment ALTER COLUMN appointment_id SET DEFAULT nextval('hospital.appointment_appointment_id_seq'::regclass);


ALTER TABLE ONLY hospital.department ALTER COLUMN department_id SET DEFAULT nextval('hospital.department_department_id_seq'::regclass);


ALTER TABLE ONLY hospital.diagnosis ALTER COLUMN diagnosis_id SET DEFAULT nextval('hospital.diagnosis_diagnosis_id_seq'::regclass);


ALTER TABLE ONLY hospital.doctor ALTER COLUMN doctor_id SET DEFAULT nextval('hospital.doctor_doctor_id_seq'::regclass);


ALTER TABLE ONLY hospital.doctor_availability ALTER COLUMN availability_id SET DEFAULT nextval('hospital.doctor_availability_availability_id_seq'::regclass);


ALTER TABLE ONLY hospital.emergency_visit ALTER COLUMN emergency_id SET DEFAULT nextval('hospital.emergency_visit_emergency_id_seq'::regclass);


ALTER TABLE ONLY hospital.medical_record ALTER COLUMN record_id SET DEFAULT nextval('hospital.medical_record_record_id_seq'::regclass);


ALTER TABLE ONLY hospital.medication ALTER COLUMN medication_id SET DEFAULT nextval('hospital.medication_medication_id_seq'::regclass);


ALTER TABLE ONLY hospital.patient ALTER COLUMN patient_id SET DEFAULT nextval('hospital.patient_patient_id_seq'::regclass);


ALTER TABLE ONLY hospital.prescription ALTER COLUMN prescription_id SET DEFAULT nextval('hospital.prescription_prescription_id_seq'::regclass);


ALTER TABLE ONLY hospital.prescription_item ALTER COLUMN item_id SET DEFAULT nextval('hospital.prescription_item_item_id_seq'::regclass);


ALTER TABLE ONLY hospital.visit ALTER COLUMN visit_id SET DEFAULT nextval('hospital.visit_visit_id_seq'::regclass);


COPY hospital.appointment (appointment_id, patient_id, doctor_id, start_time, end_time, status, created_at) FROM stdin;
1	1	1	2026-11-16 09:00:00	2026-11-16 09:30:00	Scheduled	2026-11-14 13:13:20.003116
\.


COPY hospital.department (department_id, name, location, description) FROM stdin;
1	Cardiology	Block A - Floor 1	Heart diseases
2	Neurology	Block A - Floor 2	Nervous system
3	Pediatrics	Block B - Floor 1	Child healthcare
4	Emergency Medicine	Ground Floor	Emergency services
5	Dermatology	Block B - Floor 2	Skin diseases
\.


COPY hospital.diagnosis (diagnosis_id, code, description) FROM stdin;
1	D001	Hypertension
2	D002	Type 2 Diabetes
3	D003	Asthma
4	D004	Migraine
5	D005	Seasonal Allergy
\.


COPY hospital.doctor (doctor_id, department_id, first_name, last_name, specialty, phone, email) FROM stdin;
1	1	Ahmed	Benali	Cardiology	0550000001	ahmed@hospital.dz
2	2	Sara	Mansouri	Neurology	0550000002	sara@hospital.dz
3	3	Karim	Bouzid	Pediatrics	0550000003	karim@hospital.dz
4	4	Lina	Haddad	Emergency Medicine	0550000004	lina@hospital.dz
\.


COPY hospital.doctor_availability (availability_id, doctor_id, day_of_week, start_time, end_time) FROM stdin;
1	1	1	08:00:00	12:00:00
2	1	1	13:00:00	17:00:00
3	1	2	08:00:00	12:00:00
4	2	1	09:00:00	13:00:00
5	2	3	08:00:00	12:00:00
6	3	2	08:00:00	16:00:00
7	4	1	00:00:00	23:59:00
\.


COPY hospital.emergency_visit (emergency_id, visit_id, arrival_time, triage_level, referral_source) FROM stdin;
\.


COPY hospital.medical_record (record_id, patient_id, blood_group, medical_history, chronic_conditions, updated_at) FROM stdin;
1	1	A+	Previous medical consultation in 2024	None	2026-11-14 12:57:43.7074
\.


COPY hospital.medication (medication_id, name, description) FROM stdin;
1	Paracetamol	Used to relieve pain and fever
2	Amoxicillin	Antibiotic medication
3	Ibuprofen	Used to relieve pain and inflammation
4	Metformin	Medication used to manage type 2 diabetes
5	Salbutamol	Medication used to relieve asthma symptoms
\.


COPY hospital.patient (patient_id, first_name, last_name, date_of_birth, gender, phone, email, address, allergies, created_at) FROM stdin;
1	Anis	Hammoudi	2005-10-14	Male	0555682494	hammoudianis25@gmail.com	(ciloc,Constantine,25000)	{Penicillin,Peanuts}	2026-11-14 12:49:41.670927
\.


COPY hospital.prescription (prescription_id, visit_id, prescription_date) FROM stdin;
\.


COPY hospital.prescription_item (item_id, prescription_id, medication_id, dosage, frequency, duration_days) FROM stdin;
\.


COPY hospital.visit (visit_id, patient_id, doctor_id, appointment_id, visit_date, visit_type, notes) FROM stdin;
\.


COPY hospital.visit_diagnosis (visit_id, diagnosis_id) FROM stdin;
\.


SELECT pg_catalog.setval('hospital.appointment_appointment_id_seq', 1, true);


SELECT pg_catalog.setval('hospital.department_department_id_seq', 5, true);


SELECT pg_catalog.setval('hospital.diagnosis_diagnosis_id_seq', 5, true);


SELECT pg_catalog.setval('hospital.doctor_availability_availability_id_seq', 7, true);


SELECT pg_catalog.setval('hospital.doctor_doctor_id_seq', 4, true);


SELECT pg_catalog.setval('hospital.emergency_visit_emergency_id_seq', 1, false);


SELECT pg_catalog.setval('hospital.medical_record_record_id_seq', 1, true);


SELECT pg_catalog.setval('hospital.medication_medication_id_seq', 5, true);


SELECT pg_catalog.setval('hospital.patient_patient_id_seq', 1, true);


SELECT pg_catalog.setval('hospital.prescription_item_item_id_seq', 1, false);


SELECT pg_catalog.setval('hospital.prescription_prescription_id_seq', 1, false);




SELECT pg_catalog.setval('hospital.visit_visit_id_seq', 1, false);




ALTER TABLE ONLY hospital.appointment
    ADD CONSTRAINT appointment_pkey PRIMARY KEY (appointment_id);




ALTER TABLE ONLY hospital.department
    ADD CONSTRAINT department_name_key UNIQUE (name);



ALTER TABLE ONLY hospital.department
    ADD CONSTRAINT department_pkey PRIMARY KEY (department_id);



ALTER TABLE ONLY hospital.diagnosis
    ADD CONSTRAINT diagnosis_code_key UNIQUE (code);




ALTER TABLE ONLY hospital.diagnosis
    ADD CONSTRAINT diagnosis_pkey PRIMARY KEY (diagnosis_id);




ALTER TABLE ONLY hospital.doctor_availability
    ADD CONSTRAINT doctor_availability_doctor_id_day_of_week_start_time_key UNIQUE (doctor_id, day_of_week, start_time);




ALTER TABLE ONLY hospital.doctor_availability
    ADD CONSTRAINT doctor_availability_pkey PRIMARY KEY (availability_id);




ALTER TABLE ONLY hospital.doctor
    ADD CONSTRAINT doctor_email_key UNIQUE (email);



ALTER TABLE ONLY hospital.doctor
    ADD CONSTRAINT doctor_pkey PRIMARY KEY (doctor_id);




ALTER TABLE ONLY hospital.emergency_visit
    ADD CONSTRAINT emergency_visit_pkey PRIMARY KEY (emergency_id);



ALTER TABLE ONLY hospital.emergency_visit
    ADD CONSTRAINT emergency_visit_visit_id_key UNIQUE (visit_id);




ALTER TABLE ONLY hospital.medical_record
    ADD CONSTRAINT medical_record_patient_id_key UNIQUE (patient_id);




ALTER TABLE ONLY hospital.medical_record
    ADD CONSTRAINT medical_record_pkey PRIMARY KEY (record_id);



ALTER TABLE ONLY hospital.medication
    ADD CONSTRAINT medication_pkey PRIMARY KEY (medication_id);



ALTER TABLE ONLY hospital.patient
    ADD CONSTRAINT patient_email_key UNIQUE (email);




ALTER TABLE ONLY hospital.patient
    ADD CONSTRAINT patient_pkey PRIMARY KEY (patient_id);




ALTER TABLE ONLY hospital.prescription_item
    ADD CONSTRAINT prescription_item_pkey PRIMARY KEY (item_id);



ALTER TABLE ONLY hospital.prescription_item
    ADD CONSTRAINT prescription_item_prescription_id_medication_id_key UNIQUE (prescription_id, medication_id);




ALTER TABLE ONLY hospital.prescription
    ADD CONSTRAINT prescription_pkey PRIMARY KEY (prescription_id);




ALTER TABLE ONLY hospital.visit
    ADD CONSTRAINT visit_appointment_id_key UNIQUE (appointment_id);



ALTER TABLE ONLY hospital.visit_diagnosis
    ADD CONSTRAINT visit_diagnosis_pkey PRIMARY KEY (visit_id, diagnosis_id);



ALTER TABLE ONLY hospital.visit
    ADD CONSTRAINT visit_pkey PRIMARY KEY (visit_id);




ALTER TABLE ONLY hospital.appointment
    ADD CONSTRAINT fk_appointment_doctor FOREIGN KEY (doctor_id) REFERENCES hospital.doctor(doctor_id);




ALTER TABLE ONLY hospital.appointment
    ADD CONSTRAINT fk_appointment_patient FOREIGN KEY (patient_id) REFERENCES hospital.patient(patient_id);




ALTER TABLE ONLY hospital.doctor_availability
    ADD CONSTRAINT fk_availability_doctor FOREIGN KEY (doctor_id) REFERENCES hospital.doctor(doctor_id) ON DELETE CASCADE;



ALTER TABLE ONLY hospital.doctor
    ADD CONSTRAINT fk_doctor_department FOREIGN KEY (department_id) REFERENCES hospital.department(department_id);




ALTER TABLE ONLY hospital.emergency_visit
    ADD CONSTRAINT fk_emergency_visit FOREIGN KEY (visit_id) REFERENCES hospital.visit(visit_id) ON DELETE CASCADE;



ALTER TABLE ONLY hospital.prescription_item
    ADD CONSTRAINT fk_item_medication FOREIGN KEY (medication_id) REFERENCES hospital.medication(medication_id);



ALTER TABLE ONLY hospital.prescription_item
    ADD CONSTRAINT fk_item_prescription FOREIGN KEY (prescription_id) REFERENCES hospital.prescription(prescription_id) ON DELETE CASCADE;



ALTER TABLE ONLY hospital.medical_record
    ADD CONSTRAINT fk_medical_record_patient FOREIGN KEY (patient_id) REFERENCES hospital.patient(patient_id) ON DELETE CASCADE;



ALTER TABLE ONLY hospital.prescription
    ADD CONSTRAINT fk_prescription_visit FOREIGN KEY (visit_id) REFERENCES hospital.visit(visit_id);




ALTER TABLE ONLY hospital.visit_diagnosis
    ADD CONSTRAINT fk_vd_diagnosis FOREIGN KEY (diagnosis_id) REFERENCES hospital.diagnosis(diagnosis_id);



ALTER TABLE ONLY hospital.visit_diagnosis
    ADD CONSTRAINT fk_vd_visit FOREIGN KEY (visit_id) REFERENCES hospital.visit(visit_id) ON DELETE CASCADE;



ALTER TABLE ONLY hospital.visit
    ADD CONSTRAINT fk_visit_appointment FOREIGN KEY (appointment_id) REFERENCES hospital.appointment(appointment_id);




ALTER TABLE ONLY hospital.visit
    ADD CONSTRAINT fk_visit_doctor FOREIGN KEY (doctor_id) REFERENCES hospital.doctor(doctor_id);



ALTER TABLE ONLY hospital.visit
    ADD CONSTRAINT fk_visit_patient FOREIGN KEY (patient_id) REFERENCES hospital.patient(patient_id);



\unrestrict 1SbvB922eQ8muBFZZf6wsFw0lEBaJHKfRF18WelErxji8Og5PGFizO9YtgWg3nr