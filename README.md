# Hospital Management System (Capstone Project)

## How to Start
1. Open your terminal in this folder.
2. Run this command:
   docker compose up -d

Everything (tables, data, functions, security roles) will load automatically.

## How to Connect
To open the database, run:
   psql -h localhost -U student -d advdb

---

## Part 1: PostgreSQL Core (Completed)
Here is what is inside the database:

- **14 Tables:** Fully normalized with Primary Keys, Foreign Keys, and Constraints.
- **Object-Relational Features:** We use custom composite types (`hospital.address`) and an array column for patient allergies (`patient.allergies`).
- **PL/pgSQL Logic:** 2 functions, 1 trigger, and 1 procedure.
- **Views:** 1 standard view (`v_patient_visit_summary`) and 1 materialized view (`mv_doctor_workload`).
- **Security:** 3 roles (`app_read`, `app_write`, `app_admin`) with Row-Level Security (RLS) enabled on the `appointment` table.
- **Concurrency Safety:** Double-booking is blocked by an exclusion constraint (`appointment_no_doctor_overlap`).

---

## How to Test (Copy & Paste)
Run these commands inside `psql` to see the features in action:

**1. Test custom types and arrays:**
   SELECT patient_id, (home_address).city, allergies FROM hospital.patient LIMIT 3;

**2. Test a function:**
   SELECT hospital.fn_patient_age(1);

**3. Test the Materialized View:**
   REFRESH MATERIALIZED VIEW hospital.mv_doctor_workload;
   SELECT * FROM hospital.mv_doctor_workload LIMIT 3;

**4. Test Row-Level Security (RLS):**
   SET ROLE app_write;
   SET hospital.current_doctor_id = 5;
   SELECT count(*) FROM hospital.appointment;
   RESET ROLE;