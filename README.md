
# Hospital Management System — Installation Guide

This guide explains how to install, configure, and run the Hospital Management System from the beginning on a new Windows computer.

The project contains two database components:

- **Component A:** PostgreSQL 18 — relational hospital database.
- **Component B:** MongoDB 8 — patient medical history and visits.

Both databases run with Docker. You do not need to install PostgreSQL or MongoDB manually.

---

# PART 1 — Requirements

Before starting, install the following software.

## 1. Install Docker Desktop

1. Open the official Docker website: https://www.docker.com/products/docker-desktop/
2. Download Docker Desktop for Windows.
3. Install it.
4. Restart your computer if requested.
5. Open Docker Desktop.
6. Wait until Docker shows that it is running.

## 2. Install Git (if you will download the project using Git)

Download it from: https://git-scm.com/downloads

If you receive the project as a ZIP file, Git is not necessary.

## 3. Check Docker installation

Open PowerShell and run:

```powershell
docker --version
docker compose version
```

Both commands should display version information.

---

# PART 2 — Get the Project

1. Receive the complete project folder or download the repository.
2. If it is a ZIP file, extract it.
3. Open PowerShell.
4. Move into the project folder.

Example:

```powershell
cd "C:\Users\YOUR_USERNAME\Desktop\hospital-management-system"
```

Replace `YOUR_USERNAME` with your Windows username.

**Important:** Run all commands in this guide from the main project folder, where `docker-compose.yml` is located.

## Check the project structure

The project should contain these important files and folders:

```text
hospital-management-system/
│
├── docker-compose.yml
│
├── docker/
│   └── init.sql
│
├── sql/
│   ├── schema_and_data.sql
│   ├── plpgsql.sql
│   ├── views.sql
│   ├── security.sql
│   └── roles.sql
│
├── mongo/
│   ├── seed.js
│   ├── queries.js
│   └── README.md
│
└── README.md
```

Do not remove or rename these files. The Docker configuration depends on the folder structure.

---

# PART 3 — Component A: PostgreSQL

## 1. Start PostgreSQL

Make sure Docker Desktop is running.

In PowerShell, from the project folder, execute:

```powershell
docker compose up -d
```

Docker downloads PostgreSQL 18 if it is not already installed and starts the container.

The first startup automatically creates the database and executes:

- `schema_and_data.sql`
- `plpgsql.sql`
- `views.sql`
- `security.sql`

This is controlled by `docker/init.sql`.

Wait until the PostgreSQL container is healthy.

Check the containers:

```powershell
docker ps
```

You should see:

```text
hospital-postgres
```

## 2. PostgreSQL connection information

Use these details to connect:

| Setting | Value |
|---|---|
| Database | advdb |
| Username | student |
| Password | student |
| Host | localhost |
| Port | 5432 |
| Version | PostgreSQL 18 |

## 3. Open PostgreSQL

Run:

```powershell
docker exec -it hospital-postgres psql -U student -d advdb
```

You should enter the PostgreSQL terminal:

```text
advdb=#
```

## 4. Check the tables

Inside PostgreSQL, execute:

```sql
\dt
```

This displays the tables.

To check the views:

```sql
\dv
```

To check the functions:

```sql
\df
```

To leave PostgreSQL:

```sql
\q
```

Component A is running when the database, tables, and SQL objects are available.

---

# PART 4 — Component B: MongoDB

## 1. Start MongoDB

From the main project folder, execute:

```powershell
docker compose --profile doc up -d
```

This starts MongoDB along with PostgreSQL.

Check the containers:

```powershell
docker ps
```

You should see:

```text
hospital-postgres
hospital-mongo
```

## 2. MongoDB connection information

| Setting | Value |
|---|---|
| Database | hospital_db |
| Collection | patient_records |
| Username | student |
| Password | student |
| Host | localhost |
| Host port | 27018 |
| Container port | 27017 |
| Version | MongoDB 8 |

## 3. Load the sample data

The MongoDB database is populated using the seed script.

Run:

```powershell
Get-Content .\mongo\seed.js -Raw | docker exec -i hospital-mongo mongosh -u student -p student --authenticationDatabase admin --quiet
```

Expected result:

```text
MongoDB seed completed successfully!
Total patients: 5
```

The script creates the collection if necessary, inserts five sample patients, and creates three indexes.

## 4. Check the MongoDB database

Open MongoDB:

```powershell
docker exec -it hospital-mongo mongosh -u student -p student --authenticationDatabase admin
```

Inside MongoDB, execute:

```javascript
use hospital_db
```

Check the collection:

```javascript
show collections
```

Count the patients:

```javascript
db.patient_records.countDocuments()
```

Expected result:

```text
5
```

Leave MongoDB:

```javascript
exit
```

## 5. Execute the five queries

Run this command in PowerShell:

```powershell
Get-Content .\mongo\queries.js -Raw | docker exec -i hospital-mongo mongosh -u student -p student --authenticationDatabase admin --quiet
```

The five queries demonstrate:

1. Display all patients.
2. Find patients diagnosed with Migraine.
3. Find patients treated by Dr. Karim Benali.
4. Find patients with chest pain.
5. Count visits per patient using MongoDB aggregation.

Expected results include:

- Five patients in Query 1.
- Sara Mansouri in Query 2.
- Three patients in Query 3.
- Ali Brahimi in Query 4.
- Sara has two visits; the other patients have one visit each in Query 5.

---

# PART 5 — Run Both Components Together

To start both databases with one command:

```powershell
docker compose --profile doc up -d
```

Check their status:

```powershell
docker ps
```

You should see:

- `hospital-postgres`
- `hospital-mongo`

PostgreSQL is Component A and MongoDB is Component B.

---

# PART 6 — Stop and Restart the Project

## Stop the containers

```powershell
docker compose down
```

This stops the containers but keeps the database data in Docker volumes.

## Start again later

```powershell
docker compose --profile doc up -d
```

Your saved database data remains available.

## Reset the project completely

**Warning:** This deletes the PostgreSQL and MongoDB data stored in this project's Docker volumes.

Only use this when you want a fresh installation:

```powershell
docker compose down -v
```

Then recreate both databases:

```powershell
docker compose --profile doc up -d
```

PostgreSQL will run its initialization scripts again.

MongoDB will start, but you must load its sample data again:

```powershell
Get-Content .\mongo\seed.js -Raw | docker exec -i hospital-mongo mongosh -u student -p student --authenticationDatabase admin --quiet
```

Then test the MongoDB queries:

```powershell
Get-Content .\mongo\queries.js -Raw | docker exec -i hospital-mongo mongosh -u student -p student --authenticationDatabase admin --quiet
```

---

# PART 7 — Troubleshooting

## Problem 1: Docker is not running

Open Docker Desktop and wait until it is fully started.

## Problem 2: Port 5432 is already in use

Another PostgreSQL service may already be using port 5432. Stop that service or change the host port in `docker-compose.yml`.

## Problem 3: MongoDB port conflict

The project uses host port 27018 mapped to container port 27017.

The MongoDB service should contain:

```yaml
ports:
  - "27018:27017"
```

If another application is using port 27018, choose a different free host port.

## Problem 4: PostgreSQL tables were not created

The initialization scripts run only when PostgreSQL uses a new, empty data volume.

If you want to rebuild the database from the beginning, use:

```powershell
docker compose down -v
docker compose --profile doc up -d
```

Remember that this deletes the project's stored database data.

## Problem 5: MongoDB has no patient records

Run the seed script again:

```powershell
Get-Content .\mongo\seed.js -Raw | docker exec -i hospital-mongo mongosh -u student -p student --authenticationDatabase admin --quiet
```

---

# Final Checklist

- [ ] Docker Desktop installed and running.
- [ ] Complete project folder received.
- [ ] PostgreSQL container running.
- [ ] PostgreSQL database `advdb` created.
- [ ] PostgreSQL tables and SQL objects available.
- [ ] MongoDB container running.
- [ ] MongoDB database `hospital_db` created.
- [ ] Five patient documents inserted.
- [ ] Three MongoDB indexes created.
- [ ] All five MongoDB queries executed successfully.

**End of installation guide.**
