# Component B — MongoDB for Patient Medical Histories

## 1. Chosen Technology

For Component B, we chose MongoDB to manage patient medical histories and their visits in the Hospital Management System.

MongoDB is a document-oriented NoSQL database. It is suitable for this part because patient information contains nested data and repeated visits.

## 2. Data Model

We created a database called `hospital_db` with a collection named `patient_records`.

Each patient is stored as one document containing:
- Patient ID, name, and gender.
- An array of visits.
- Doctor information inside each visit.
- Symptoms, diagnosis, treatment, and medical test results.

This is a native MongoDB document model. Visits are embedded inside patient documents instead of being stored as separate relational tables.

## 3. Access Pattern and Why MongoDB Fits

The main access pattern is retrieving a patient's medical history, including all their visits, diagnoses, treatments, and test results.

MongoDB fits this access pattern because related information is stored together in one document. We can retrieve a patient's complete history without performing multiple joins.

The model is also flexible. For example, one visit can contain several tests, while another visit may have no tests. New fields can be added when necessary.

We created three indexes to support searches by patient ID, patient name, and visit diagnosis.

## 4. Queries and Aggregation

We inserted five fictional patient records and implemented five meaningful queries:

1. Display all patients.
2. Find patients diagnosed with Migraine.
3. Find patients treated by a specific doctor.
4. Find patients with chest pain.
5. Count the number of visits for each patient using MongoDB aggregation.

All five queries were executed successfully.

## 5. What We Would Lose by Keeping This Part in PostgreSQL

If we kept all medical history data only in PostgreSQL, retrieving a complete patient history would generally require joining several related tables, such as patients, visits, doctors, diagnoses, treatments, and tests.

MongoDB allows us to keep this related information together in one document, making the patient-history access pattern simpler.

However, MongoDB also has limitations. Embedding doctor information can duplicate data, and updating repeated information may require changing multiple documents. PostgreSQL remains more suitable for complex relationships, joins, and relational constraints.

## 6. Conclusion

We use PostgreSQL as the relational backbone of the Hospital Management System and MongoDB for nested patient medical histories. Each database is used for the type of data and access pattern it handles well.