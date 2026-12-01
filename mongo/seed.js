
const db = db.getSiblingDB("hospital_db");


if (!db.getCollectionNames().includes("patient_records")) {
    db.createCollection("patient_records");
}

db.patient_records.deleteMany({});


db.patient_records.insertMany([
    {
        patientId: 1,
        name: "Ali Brahimi",
        gender: "M",
        visits: [
            {
                visitDate: ISODate("2026-10-10"),
                doctor: {
                    name: "Dr. Karim Benali",
                    specialty: "Cardiologist"
                },
                symptoms: ["chest pain", "tiredness"],
                diagnosis: "High blood pressure",
                treatment: ["blood pressure medicine"],
                tests: [
                    { name: "BP", result: "150/95" },
                    { name: "ECG", result: "Normal" }
                ]
            }
        ]
    },
    {
        patientId: 2,
        name: "Sara Mansouri",
        gender: "F",
        visits: [
            {
                visitDate: ISODate("2026-10-15"),
                doctor: {
                    name: "Dr. Karim Benali",
                    specialty: "Cardiologist"
                },
                symptoms: ["headache", "dizziness"],
                diagnosis: "Migraine",
                treatment: ["rest", "pain relief medicine"],
                tests: [
                    { name: "Blood test", result: "Normal" }
                ]
            },
            {
                visitDate: ISODate("2026-11-20"),
                doctor: {
                    name: "Dr. Karim Benali",
                    specialty: "Cardiologist"
                },
                symptoms: ["tiredness"],
                diagnosis: "Follow-up check",
                treatment: ["continue previous treatment"],
                tests: []
            }
        ]
    },
    {
        patientId: 3,
        name: "Omar Cherif",
        gender: "M",
        visits: [
            {
                visitDate: ISODate("2026-10-22"),
                doctor: {
                    name: "Dr. Yacine Messaoud",
                    specialty: "Emergency physician"
                },
                symptoms: ["stomach pain", "nausea"],
                diagnosis: "Stomach infection",
                treatment: ["rest", "fluids"],
                tests: [
                    { name: "Blood test", result: "Infection detected" }
                ]
            }
        ]
    },
    {
        patientId: 4,
        name: "Lina Zerrouki",
        gender: "F",
        visits: [
            {
                visitDate: ISODate("2026-11-05"),
                doctor: {
                    name: "Dr. Yacine Messaoud",
                    specialty: "Emergency physician"
                },
                symptoms: ["back pain"],
                diagnosis: "Muscle strain",
                treatment: ["rest", "physical therapy"],
                tests: [
                    { name: "X-ray", result: "No fracture" }
                ]
            }
        ]
    },
    {
        patientId: 5,
        name: "Walid Meziane",
        gender: "M",
        visits: [
            {
                visitDate: ISODate("2026-11-12"),
                doctor: {
                    name: "Dr. Karim Benali",
                    specialty: "Cardiologist"
                },
                symptoms: ["shortness of breath"],
                diagnosis: "Needs further examination",
                treatment: ["medical follow-up"],
                tests: [
                    { name: "ECG", result: "Further examination needed" }
                ]
            }
        ]
    }
]);


db.patient_records.createIndex({ patientId: 1 }, { unique: true });
db.patient_records.createIndex({ name: 1 });
db.patient_records.createIndex({ "visits.diagnosis": 1 });

print("MongoDB seed completed successfully!");
print("Total patients: " + db.patient_records.countDocuments());
