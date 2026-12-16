# GIU Germany Connect

A web portal for academic cooperation between the German International University (GIU) and its partners in Germany. Students find and apply to thesis topics, short programs and exchange semesters. Coordinators manage agreements, professor visits, applications and interviews.

This is a university database project (Winter 2026). It is not an official GIU product, and all people, agreements and applications in the sample data are made up.

## What it does

| Role | Can do |
|---|---|
| **System Admin** | Create accounts, view people, change account status, manage the academic catalogue, send notifications |
| **Student** | Update their profile, browse opportunities and check eligibility, apply, withdraw, follow interviews and participations |
| **Cooperation Coordinator** | Manage agreements, schedule professor visits and agendas, view the partner dashboard |
| **Program Coordinator** | Create programs, set eligibility, review applications, schedule interviews, decide, create participations |
| **Partner Professor** | Request visits, view agendas, join research projects |
| **GIU Academic** | Create research projects |
| **Topic Provider** | Submit thesis topics and follow their applications |
| **Company Representative** | View their profile and notifications |

## Screenshots

All names and data shown are made up.

**Students browse opportunities and see which ones they are eligible for**

![Table of open opportunities with Apply buttons for the eligible ones](docs/screenshots/opportunities.png)

**Program Coordinators review applications, decide and schedule interviews**

![Table of applications with status, decision and interview forms](docs/screenshots/review-applications.png)

**Students follow their interviews and participations**

![Tables of a student's interviews and participations with their status](docs/screenshots/interviews-participations.png)

**Cooperation Coordinators compare partner universities**

![Dashboard table of partner universities with agreements, students and visits](docs/screenshots/partner-dashboard.png)

## How it was built

| Step | Result |
|---|---|
| **1. Design** | [EERD](docs/EERD.pdf) with specialization, weak entities and multivalued attributes |
| **2. Database** | [Relational schema](docs/relational-schema.md), then 67 tables and 135 stored procedures and functions in SQL Server |
| **3. Website** | ASP.NET Core Razor Pages site that calls those procedures and functions |

**Technologies:** C#, ASP.NET Core Razor Pages (.NET 10), SQL Server, T-SQL, Microsoft.Data.SqlClient, Bootstrap 5

### Details worth a look

- Business rules live in the database. For example, `DecideApplication` refuses an acceptance when the opportunity is full, or when the student already holds an accepted thesis.
- Passwords are stored as salted PBKDF2 hashes, and every SQL value is sent as a parameter.
- Account status is checked on every request, so a suspended user is signed out straight away.

## Run it

You need Windows, the [.NET 10 SDK](https://dotnet.microsoft.com/download) and SQL Server LocalDB.

> **Warning:** `Tables.sql` deletes any existing database named `GIU_Germany_Connect`.

1. In SQL Server Management Studio, connect to `(localdb)\MSSQLLocalDB` and run these files from `GIUGermanyConnect/Database`, in order:
   1. `Tables.sql`
   2. `Insertions.sql`
   3. `Procedures.sql`
   4. `Executions.sql` (optional: demo calls that add more sample data)
2. Start the website:

   ```powershell
   cd GIUGermanyConnect
   dotnet run --launch-profile http
   ```

3. Open http://localhost:5073, click **Log in**, then **Register the first System Admin**. That admin creates the other accounts.

## Project structure

```text
docs/                  EERD, relational schema and screenshots
GIUGermanyConnect/
  Database/            SQL scripts
  Pages/               Razor Pages, grouped by feature
  Services/            Database access, accounts, profile pictures
  Program.cs           Startup, login cookie and role policies
```

## Use of AI

The database design, tables, data, procedures and functions were made without AI. GitHub Copilot created the first version of the website and the SQL for accounts and profile pictures. Claude Code was used to fix and improve it.

## Thanks

Thank you to my teammates, who built this project with me.
