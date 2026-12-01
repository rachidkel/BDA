

const db = db.getSiblingDB("hospital_db");


print("\nQUERY 1: All patients");

db.patient_records.find(
    {},
    { _id: 0, patientId: 1, name: 1, gender: 1 }
).forEach(printjson);



print("\nQUERY 2: Patients diagnosed with Migraine");

db.patient_records.find(
    { "visits.diagnosis": "Migraine" },
    { _id: 0, patientId: 1, name: 1, "visits.diagnosis": 1 }
).forEach(printjson);



print("\nQUERY 3: Patients treated by Dr. Karim Benali");

db.patient_records.find(
    { "visits.doctor.name": "Dr. Karim Benali" },
    { _id: 0, patientId: 1, name: 1 }
).forEach(printjson);



print("\nQUERY 4: Patients with chest pain");

db.patient_records.find(
    { "visits.symptoms": "chest pain" },
    { _id: 0, patientId: 1, name: 1 }
).forEach(printjson);



print("\nQUERY 5: Number of visits per patient");

db.patient_records.aggregate([
    {
        $project: {
            _id: 0,
            patientId: 1,
            name: 1,
            totalVisits: { $size: "$visits" }
        }
    },
    {
        $sort: { totalVisits: -1 }
    }
]).forEach(printjson);
