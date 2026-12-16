
CREATE OR REPLACE VIEW v_upcoming_appointments
WITH (security_invoker = true) AS
SELECT a.appt_id,
       p.full_name  AS patient,
       d.full_name  AS doctor,
       d.specialty,
       a.appt_time,
       a.reason
FROM appointment a
JOIN patient p ON p.patient_id = a.patient_id
JOIN doctor  d ON d.staff_id   = a.doctor_id
WHERE a.status = 'booked'
  AND a.appt_time >= now()
ORDER BY a.appt_time;


DROP MATERIALIZED VIEW IF EXISTS mv_doctor_stats;

CREATE MATERIALIZED VIEW mv_doctor_stats AS
SELECT d.staff_id,
       d.full_name,
       d.specialty,
       dep.name AS department,
       COUNT(a.appt_id)                                  AS total_appointments,
       COUNT(a.appt_id) FILTER (WHERE a.status = 'done')      AS done,
       COUNT(a.appt_id) FILTER (WHERE a.status = 'cancelled') AS cancelled
FROM doctor d
JOIN department dep ON dep.dept_id = d.dept_id
LEFT JOIN appointment a ON a.doctor_id = d.staff_id
GROUP BY d.staff_id, d.full_name, d.specialty, dep.name;

CREATE UNIQUE INDEX idx_mv_doctor_stats ON mv_doctor_stats (staff_id);
