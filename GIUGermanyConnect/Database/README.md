# GIU Germany Connect database setup

The SQL scripts are designed for Microsoft SQL Server.

## Setup order

Run the scripts in SQL Server Management Studio or with `sqlcmd` in this order:

1. `Tables.sql`
2. `Insertions.sql`
3. `Procedures.sql`
4. `Executions.sql` only when you want to run the Milestone 2 demonstration calls.

`Tables.sql` creates the `GIU_Germany_Connect` database and currently recreates it by dropping an existing database with the same name. Use this script only for a fresh development database or after taking a backup. Do not run it automatically when the web application starts.

## Application connection

Set `ConnectionStrings:DefaultConnection` in `appsettings.json` or an environment-specific configuration file to the SQL Server instance that hosts `GIU_Germany_Connect`. Do not commit production credentials.

The Milestone 3 additions include:

- `Person.profile_picture_path` for the generated profile-image URL.
- `User_Account` for hashed credentials, roles, account activation, and timestamps.
- `RegisterUserAccount` for registering an account against an existing `Person`.
- `GetUserAccount` for loading a login record.
- `CreatePerson` for creating the base person record during registration.
- `UpdateProfilePicture` for updating the authenticated user's picture path.

Profile images are saved by the web application under `wwwroot/uploads/profile-pictures` using generated filenames. JPG, PNG, and WebP files up to 5 MB are accepted. Existing pictures are removed after a replacement is successfully recorded in the database.

The application uses parameterized SQL commands and does not recreate or seed the database during startup.

## Milestone 3 account and workflow notes

- Public registration is limited to Student accounts and requires the student number, academic program, semester, GPA, and language level. Role selection is not exposed publicly; all other roles are provisioned by a System Admin. The initial System Admin bootstrap is a separate Development-only setup path for a fresh database with no System Admin account.
- System Admins provision supported role-specific accounts through the Admin page. The application uses the existing `AddStudent`, `AddGIUAcademic`, `AddPartnerProfessor`, `AddCompanyRep`, and `RegisterUserAccount` procedures; the web layer hashes passwords and commits profile plus account creation transactionally.
- Cooperation coordinators manage their visits and agendas; Partner Professors can submit visit requests and view agendas for their own visits. Program coordinators configure short and mobility programs and opportunity eligibility. Topic Providers submit thesis topics through the existing thesis-topic procedures.
- These workflows rely on the current `Procedures.sql` definitions. Do not rerun `Tables.sql` against a database containing records; it drops and recreates the database. Database startup is read/write only for the requested application actions and does not apply schema changes automatically.
