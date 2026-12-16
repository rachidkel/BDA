 

\set ON_ERROR_STOP on

-- ------------------------------------------------------------
-- 0. Remove tuning indexes so the "before" measurement is real
-- ------------------------------------------------------------
DROP INDEX IF EXISTS idx_appt_patient_time;
DROP INDEX IF EXISTS idx_appt_status_time;
DROP INDEX IF EXISTS idx_patient_allergies_gin;


-- ------------------------------------------------------------
-- 1. Load realistic volume
--    Target: ~50,000 patients and ~500,000 appointments
-- ------------------------------------------------------------
DO $$
DECLARE
    v_doctors INT;
BEGIN
    IF (SELECT count(*) FROM patient) >= 10000 THEN
        RAISE NOTICE 'Part C volume already loaded. Skipping data generation.';
        RETURN;
    END IF;

    RAISE NOTICE 'Loading Part C volume...';

    -- More departments: total 20
    INSERT INTO department (name)
    SELECT 'Department ' || g::text
    FROM generate_series(4, 20) AS g
    ON CONFLICT (name) DO NOTHING;

    -- More doctors: total 50
    INSERT INTO doctor (full_name, phone, hired_on, address, specialty, dept_id)
    SELECT
        'Dr. Generated ' || g::text,
        '0550' || LPAD(g::text, 6, '0'),
        DATE '2010-01-01' + ((g * 37) % 5000),
        ROW('Street ' || g::text, 'Constantine', '25000')::address_type,
        (ARRAY['Cardiologist','Pediatrician','Emergency physician','Surgeon','Radiologist'])[1 + (g % 5)],
        ((g - 1) % 20) + 1
    FROM generate_series(1, 47) AS g;

    -- 50,000 patients
    INSERT INTO patient (full_name, national_id, birth_date, gender, address, phones, allergies)
    SELECT
        'Generated Patient ' || g::text,
        '2' || LPAD(g::text, 17, '0'),
        DATE '1950-01-01' + ((random() * 27000)::int),
        CASE WHEN g % 2 = 0 THEN 'M' ELSE 'F' END,
        ROW('Street ' || g::text, 'Constantine', '25000')::address_type,
        ARRAY['07' || LPAD(((g * 7919) % 100000000)::text, 8, '0')],
        CASE
            WHEN g % 100 = 0 THEN ARRAY['penicillin']
            WHEN g % 100 = 1 THEN ARRAY['peanuts', 'dust']
            WHEN g % 100 = 2 THEN ARRAY['aspirin']
            ELSE ARRAY[]::TEXT[]
        END
    FROM generate_series(1, 50000) AS g;

    SELECT count(*) INTO v_doctors FROM doctor;

    -- 500,000 appointments
    INSERT INTO appointment (patient_id, doctor_id, appt_time, reason, status)
    SELECT
        ((i % 50000) + 1)::int,
        d.ids[1 + ((i % d.cnt)::int)],
        TIMESTAMP '2024-01-01 08:00:00'
            + (((i / d.cnt)::int) * INTERVAL '6 hours'),
        (ARRAY['Check-up','Chest pain','Fever','Back pain','Follow-up','Headache'])[1 + ((i % 6)::int)],
        CASE
            WHEN i % 100 < 70 THEN 'done'
            WHEN i % 100 < 85 THEN 'booked'
            ELSE 'cancelled'
        END
    FROM generate_series(1, 500000) AS i
    CROSS JOIN (
        SELECT array_agg(staff_id ORDER BY staff_id) AS ids,
               count(*) AS cnt
        FROM doctor
    ) AS d;

    RAISE NOTICE 'Loaded: % patients, % doctors, % appointments',
        (SELECT count(*) FROM patient),
        v_doctors,
        (SELECT count(*) FROM appointment);
END $$;

-- Refresh the materialized view with the new data
REFRESH MATERIALIZED VIEW mv_doctor_stats;

-- Update statistics so PostgreSQL can choose good plans
VACUUM (ANALYZE) appointment;
VACUUM (ANALYZE) patient;


-- ============================================================
-- 2. BEFORE TUNING
-- ============================================================
\echo
\echo '============================================================'
\echo 'BEFORE TUNING - no performance indexes yet'
\echo '============================================================'

-- Query 1: latest 20 appointments of one patient
EXPLAIN (ANALYZE, BUFFERS)
SELECT appt_id, doctor_id, appt_time, status
FROM appointment
WHERE patient_id = 1234
ORDER BY appt_time DESC
LIMIT 20;

-- Query 2: done appointments in one month
EXPLAIN (ANALYZE, BUFFERS)
SELECT appt_id, patient_id, doctor_id, appt_time
FROM appointment
WHERE status = 'done'
  AND appt_time >= TIMESTAMP '2024-06-01 00:00:00'
  AND appt_time <  TIMESTAMP '2024-07-01 00:00:00'
ORDER BY appt_time;

-- Query 3: patients allergic to penicillin (array search)
EXPLAIN (ANALYZE, BUFFERS)
SELECT patient_id, full_name
FROM patient
WHERE allergies @> ARRAY['penicillin'];


-- ============================================================
-- 3. ADD THE RIGHT INDEXES
-- ============================================================
\echo
\echo '============================================================'
\echo 'CREATING INDEXES'
\echo '============================================================'

-- B-tree for Query 1: equality on patient + order on time
CREATE INDEX idx_appt_patient_time
    ON appointment (patient_id, appt_time DESC);

-- B-tree for Query 2: equality on status + range/order on time
CREATE INDEX idx_appt_status_time
    ON appointment (status, appt_time);

-- GIN for Query 3: array containment on allergies
CREATE INDEX idx_patient_allergies_gin
    ON patient USING GIN (allergies);

ANALYZE appointment;
ANALYZE patient;


-- ============================================================
-- 4. AFTER TUNING
-- ============================================================
\echo
\echo '============================================================'
\echo 'AFTER TUNING'
\echo '============================================================'

EXPLAIN (ANALYZE, BUFFERS)
SELECT appt_id, doctor_id, appt_time, status
FROM appointment
WHERE patient_id = 1234
ORDER BY appt_time DESC
LIMIT 20;

EXPLAIN (ANALYZE, BUFFERS)
SELECT appt_id, patient_id, doctor_id, appt_time
FROM appointment
WHERE status = 'done'
  AND appt_time >= TIMESTAMP '2024-06-01 00:00:00'
  AND appt_time <  TIMESTAMP '2024-07-01 00:00:00'
ORDER BY appt_time;

EXPLAIN (ANALYZE, BUFFERS)
SELECT patient_id, full_name
FROM patient
WHERE allergies @> ARRAY['penicillin'];


-- ============================================================
-- 5. INDEX SIZES (for the trade-off paragraph)
-- ============================================================
\echo
\echo '============================================================'
\echo 'INDEX SIZES'
\echo '============================================================'

SELECT indexrelname AS index_name,
       pg_size_pretty(pg_relation_size(indexrelid)) AS size
FROM pg_stat_user_indexes
WHERE relname IN ('appointment', 'patient')
ORDER BY pg_relation_size(indexrelid) DESC;


-- ============================================================
-- 6. ROW COUNTS (for the report table)
-- ============================================================
\echo
\echo '============================================================'
\echo 'ROW COUNTS'
\echo '============================================================'

SELECT 'patient'     AS table_name, count(*) AS rows FROM patient
UNION ALL
SELECT 'doctor',      count(*) FROM doctor
UNION ALL
SELECT 'department',  count(*) FROM department
UNION ALL
SELECT 'appointment', count(*) FROM appointment
UNION ALL
SELECT 'audit_log',   count(*) FROM audit_log
ORDER BY table_name;