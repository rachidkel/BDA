// ============================================================================
// Advanced Databases · Chapter 4 · MongoDB seed
// Load:  docker exec -i advdb-mongo mongosh -u student -p student < mongo_seed.js
// (or paste into a mongosh session after: use company)
// ============================================================================
use company;
db.employees.drop();
db.employees.insertMany([
  { _id: 1, name: "Amina",   dept: { name: "Engineering", city: "Constantine" },
    skills: ["SQL", "Python"],       salary: 9500, active: true },
  { _id: 2, name: "Karim",   dept: { name: "Engineering", city: "Constantine" },
    skills: ["Java", "Docker"],      salary: 7200, active: true },
  { _id: 3, name: "Yasmine", dept: { name: "Sales",       city: "Algiers" },
    skills: ["CRM"],                 salary: 8800, active: true },
  { _id: 4, name: "Nour",    dept: { name: "Sales",       city: "Algiers" },
    skills: ["CRM", "English"],      salary: 5400, active: false },
  { _id: 5, name: "Sara",    dept: { name: "Research",    city: "Constantine" },
    skills: ["Python", "Stats", "ML"], salary: 10200, active: true }
]);
print("Loaded " + db.employees.countDocuments() + " employee documents.");