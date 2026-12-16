
\set ON_ERROR_STOP on

SELECT setseed(0.42);


ALTER TABLE appointment  DISABLE TRIGGER trg_audit_appointment;
ALTER TABLE prescription DISABLE TRIGGER trg_update_stock;

DO $$
DECLARE
    v_dept  INT[];
    v_doc   INT[];
    v_pat   INT[];
    v_ndoc  INT;
    v_npat  INT;
    v_first TEXT[] := ARRAY['Ahmed','Fatima','Mohamed','Khadija','Ali','Amina','Omar','Zineb',
                            'Youssef','Samira','Ibrahim','Nadia','Salim','Rania','Bilal','Yasmine',
                            'Karim','Lina','Walid','Meriem'];
    v_last  TEXT[] := ARRAY['Benali','Haddad','Messaoud','Boucif','Khelifi','Brahimi','Mansouri',
                            'Cherif','Zerrouki','Meziane','Bouzid','Slimani','Taleb','Rahmani',
                            'Ferhat','Lakhdar','Saidi','Belaid','Hamdi','Toumi'];
BEGIN
    IF (SELECT count(*) FROM patient) >= 10000 THEN
        RAISE NOTICE 'Volume already loaded: skipping.';
        RETURN;
    END IF;
    RAISE NOTICE 'Loading volume (about 30-60 seconds)...';

    
    INSERT INTO department (name)
    SELECT n FROM unnest(ARRAY['Neurology','Oncology','Orthopedics','Radiology','Surgery',
        'Dermatology','Psychiatry','Urology','Gynecology','Ophthalmology','ENT','Nephrology',
        'Endocrinology','Gastroenterology','Pulmonology','Rheumatology','Hematology']) AS n
    ON CONFLICT (name) DO NOTHING;
    SELECT array_agg(dept_id ORDER BY dept_id) INTO v_dept FROM department;

    -- entities: 47 more doctors (50 in total)
    INSERT INTO doctor (full_name, phone, hired_on, address, specialty, dept_id)
    SELECT 'Dr. ' || v_first[1 + (g % 20)] || ' ' || v_last[1 + ((g * 7) % 20)],
           '0550' || LPAD((100000 + g)::text, 6, '0'),
           DATE '2005-01-01' + ((g * 137) % 7000),
           ROW('Rue ' || g, 'Constantine', '25000')::address_type,
           'Specialist ' || (1 + (g % 20)),
           v_dept[1 + ((g - 1) % array_length(v_dept, 1))]
    FROM generate_series(1, 47) g;
    SELECT array_agg(staff_id ORDER BY staff_id) INTO v_doc FROM doctor;
    v_ndoc := array_length(v_doc, 1);

    
    INSERT INTO medication (name, stock)
    SELECT n, 100000 FROM unnest(ARRAY['Metformin','Atorvastatin','Omeprazole','Salbutamol',
        'Cetirizine','Insulin','Amlodipine','Diclofenac','Azithromycin','Loratadine',
        'Prednisone','Ramipril','Clopidogrel','Levothyroxine','Lisinopril','Furosemide']) AS n
    ON CONFLICT (name) DO NOTHING;

    -
    INSERT INTO patient (full_name, national_id, birth_date, gender, address, phones, allergies)
    SELECT v_first[1 + (g % 20)] || ' ' || v_last[1 + ((g / 20) % 20)] || ' ' || g,
           '2' || LPAD(g::text, 17, '0'),
           DATE '1940-01-01' + floor(random() * 29000)::int,
           CASE WHEN g % 2 = 0 THEN 'M' ELSE 'F' END,
           ROW('Rue ' || g, 'Constantine', '25000')::address_type,
           CASE WHEN g % 3 = 0
                THEN ARRAY['07' || LPAD(((g::bigint * 7919) % 100000000)::text, 8, '0'),
                           '05' || LPAD(((g::bigint * 104729) % 100000000)::text, 8, '0')]
                ELSE ARRAY['07' || LPAD(((g::bigint * 7919) % 100000000)::text, 8, '0')] END,
           CASE WHEN g % 100 = 0 THEN ARRAY['penicillin']
                WHEN g % 100 = 1 THEN ARRAY['peanuts', 'dust']
                WHEN g % 100 = 2 THEN ARRAY['aspirin']
                WHEN g % 100 = 3 THEN ARRAY['aspirin', 'ibuprofen']
                ELSE ARRAY[]::TEXT[] END
    FROM generate_series(1, 100000) g;
    SELECT array_agg(patient_id ORDER BY patient_id) INTO v_pat FROM patient;
    v_npat := array_length(v_pat, 1);

    
    INSERT INTO appointment (patient_id, doctor_id, appt_time, reason, status)
    SELECT v_pat[1 + ((i::bigint * 7919) % v_npat)::int],
           v_doc[1 + (i % v_ndoc)],
           TIMESTAMP '2021-01-04 08:00:00'
               + ((i / v_ndoc) / 16) * INTERVAL '1 day'
               + ((i / v_ndoc) % 16) * INTERVAL '30 minutes',
           (ARRAY['Check-up','Chest pain','Fever','Back pain','Follow-up','Headache',
                  'Cough','Skin rash'])[1 + ((hashtext(i::text)::bigint & 2147483647) % 8)::int],
           CASE WHEN i % 100 < 85 THEN 'done' ELSE 'cancelled' END
    FROM generate_series(1, 1000000) AS i;


    INSERT INTO prescription (appt_id, med_id, dosage, quantity)
    SELECT a.appt_id,
           COALESCE(
             (SELECT m.med_id FROM medication m
               WHERE lower(m.name) = ANY (p.allergies)
               LIMIT 1),
             1 + ((hashtext(a.appt_id::text || 'm')::bigint & 2147483647) % (SELECT count(*) FROM medication))::int),
           (ARRAY['1 per day','2 per day','3 per day','1 per week'])[1 + (a.appt_id % 4)],
           1 + (a.appt_id % 3)
    FROM appointment a
    JOIN patient p ON p.patient_id = a.patient_id
    WHERE a.status = 'done' AND a.appt_id % 5 < 2 AND a.appt_id > 4;

    RAISE NOTICE 'Loaded: % patients, % doctors, % appointments, % prescriptions',
        (SELECT count(*) FROM patient), v_ndoc,
        (SELECT count(*) FROM appointment), (SELECT count(*) FROM prescription);
END $$;

ALTER TABLE appointment  ENABLE TRIGGER trg_audit_appointment;
ALTER TABLE prescription ENABLE TRIGGER trg_update_stock;

REFRESH MATERIALIZED VIEW mv_doctor_stats;
VACUUM (ANALYZE) appointment;
VACUUM (ANALYZE) prescription;
VACUUM (ANALYZE) patient;
