
\set ON_ERROR_STOP on
\timing off

DROP INDEX IF EXISTS idx_appt_patient_time;
DROP INDEX IF EXISTS idx_presc_appt;
DROP INDEX IF EXISTS idx_patient_allergies_gin;
VACUUM (ANALYZE) appointment;
VACUUM (ANALYZE) prescription;
VACUUM (ANALYZE) patient;

\echo
\echo '============================================================'
\echo 'ROW COUNTS'
\echo '============================================================'
SELECT 'patient' AS table_name, count(*) AS rows FROM patient
UNION ALL SELECT 'doctor',       count(*) FROM doctor
UNION ALL SELECT 'medication',   count(*) FROM medication
UNION ALL SELECT 'appointment',  count(*) FROM appointment
UNION ALL SELECT 'prescription', count(*) FROM prescription
ORDER BY table_name;



\echo
\echo '============================================================'
\echo 'BEFORE TUNING (no performance index)'
\echo '============================================================'

\echo '--- Q1: latest 20 appointments of one patient'
EXPLAIN (ANALYZE, BUFFERS)
SELECT appt_id, doctor_id, appt_time, status
FROM appointment
WHERE patient_id = 1234
ORDER BY appt_time DESC
LIMIT 20;

\echo '--- Q2: medications prescribed to one patient (3-table join)'
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.appt_time::date AS day, m.name, p.dosage, p.quantity
FROM appointment a
JOIN prescription p ON p.appt_id = a.appt_id
JOIN medication  m ON m.med_id  = p.med_id
WHERE a.patient_id = 1234
ORDER BY a.appt_time DESC;

\echo '--- Q3: patients allergic to penicillin (array containment)'
EXPLAIN (ANALYZE, BUFFERS)
SELECT patient_id, full_name
FROM patient
WHERE allergies @> ARRAY['penicillin'];

\echo '--- write cost BEFORE: insert 100,000 appointments (rolled back, audit trigger off)'
BEGIN;
ALTER TABLE appointment DISABLE TRIGGER trg_audit_appointment;
EXPLAIN (ANALYZE)
INSERT INTO appointment (patient_id, doctor_id, appt_time, reason, status)
SELECT 1 + (g % 1000), (SELECT min(staff_id) FROM doctor),
       TIMESTAMP '2040-01-01 08:00:00' + g * INTERVAL '30 minutes', 'bench', 'done'
FROM generate_series(1, 100000) g;
ROLLBACK;

\echo
\echo '============================================================'
\echo 'CREATING INDEXES'
\echo '============================================================'
CREATE INDEX idx_appt_patient_time    ON appointment (patient_id, appt_time DESC);
CREATE INDEX idx_presc_appt           ON prescription (appt_id);
CREATE INDEX idx_patient_allergies_gin ON patient USING GIN (allergies);
ANALYZE appointment;
ANALYZE prescription;
ANALYZE patient;

\echo
\echo '============================================================'
\echo 'AFTER TUNING'
\echo '============================================================'

\echo '--- Q1'
EXPLAIN (ANALYZE, BUFFERS)
SELECT appt_id, doctor_id, appt_time, status
FROM appointment
WHERE patient_id = 1234
ORDER BY appt_time DESC
LIMIT 20;

\echo '--- Q2'
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.appt_time::date AS day, m.name, p.dosage, p.quantity
FROM appointment a
JOIN prescription p ON p.appt_id = a.appt_id
JOIN medication  m ON m.med_id  = p.med_id
WHERE a.patient_id = 1234
ORDER BY a.appt_time DESC;

\echo '--- Q3'
EXPLAIN (ANALYZE, BUFFERS)
SELECT patient_id, full_name
FROM patient
WHERE allergies @> ARRAY['penicillin'];

\echo '--- write cost AFTER: same 100,000-row insert, now maintaining the new indexes'
BEGIN;
ALTER TABLE appointment DISABLE TRIGGER trg_audit_appointment;
EXPLAIN (ANALYZE)
INSERT INTO appointment (patient_id, doctor_id, appt_time, reason, status)
SELECT 1 + (g % 1000), (SELECT min(staff_id) FROM doctor),
       TIMESTAMP '2040-01-01 08:00:00' + g * INTERVAL '30 minutes', 'bench', 'done'
FROM generate_series(1, 100000) g;
ROLLBACK;

\echo
\echo '============================================================'
\echo 'INDEX SIZES (storage trade-off)'
\echo '============================================================'
SELECT c.relname AS name,
       pg_size_pretty(pg_relation_size(c.oid)) AS size,
       CASE WHEN c.relkind = 'r' THEN 'table' ELSE 'index' END AS kind
FROM pg_class c
WHERE c.relname IN ('appointment','prescription','patient',
                    'idx_appt_patient_time','idx_presc_appt','idx_patient_allergies_gin')
ORDER BY pg_relation_size(c.oid) DESC;
