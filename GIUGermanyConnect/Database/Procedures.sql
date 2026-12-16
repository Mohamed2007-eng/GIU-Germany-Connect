USE GIU_Germany_Connect;
GO

CREATE OR ALTER FUNCTION ViewPersonInfo (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT
        p.person_id,
        p.full_name,
        p.email,
        p.phone,
        p.account_status,
        CASE
            WHEN s.person_id IS NOT NULL THEN 'Student'
            WHEN ga.person_id IS NOT NULL THEN 'GIU Academic'
            WHEN pp.person_id IS NOT NULL THEN 'Partner Professor'
            WHEN cr.person_id IS NOT NULL THEN 'Company Representative'
            ELSE 'Person'
        END AS person_role,
        s.student_no,
        s.current_semester,
        s.gpa,
        s.language_level,
        s.cv,
        s.program_id,
        ga.academic_rank,
        ga.dept_id,
        pp.title AS professor_title,
        pp.pdept_id,
        cr.company_name,
        cr.sector,
        cr.position,
        cr.location,
        CASE WHEN tp.person_id IS NOT NULL THEN 1 ELSE 0 END AS is_topic_provider,
        i.role AS interviewer_role
    FROM Person p
    LEFT JOIN Student s ON p.person_id = s.person_id
    LEFT JOIN GIU_Academic ga ON p.person_id = ga.person_id
    LEFT JOIN Partner_Professor pp ON p.person_id = pp.person_id
    LEFT JOIN Company_Rep cr ON p.person_id = cr.person_id
    LEFT JOIN Topic_Provider tp ON p.person_id = tp.person_id
    LEFT JOIN Interviewer i ON p.person_id = i.person_id
    WHERE p.person_id = @person_id
);
GO

CREATE OR ALTER PROCEDURE AddStudent
    @full_name VARCHAR(150),
    @email VARCHAR(150),
    @phone VARCHAR(30),
    @student_no VARCHAR(20),
    @current_semester INT,
    @gpa DECIMAL(3,2),
    @language_level VARCHAR(30),
    @cv VARCHAR(300),
    @program_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50001, 'Program does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Student WHERE student_no = @student_no)
        THROW 50300, 'A student with this student number already exists.', 1;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email)
        THROW 50255, 'An account with this email already exists.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Person (full_name, email, phone, account_status)
        VALUES (@full_name, @email, @phone, 'Active');
        DECLARE @person_id INT = SCOPE_IDENTITY();
        INSERT INTO Student (person_id, student_no, current_semester, gpa, language_level, cv, program_id)
        VALUES (@person_id, @student_no, @current_semester, @gpa, @language_level, @cv, @program_id);
        COMMIT TRANSACTION;
        SELECT @person_id AS NewPersonID, 'Student added successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE UpdateProfilePicture
    @person_id INT,
    @profile_picture_path VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @person_id)
        THROW 50256, 'Person does not exist.', 1;

    UPDATE Person
    SET profile_picture_path = NULLIF(@profile_picture_path, '')
    WHERE person_id = @person_id;

    SELECT 'Profile picture updated successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE CreatePerson
    @full_name VARCHAR(150),
    @email VARCHAR(150),
    @phone VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email)
        THROW 50255, 'An account with this email already exists.', 1;
    INSERT INTO Person (full_name, email, phone, account_status)
    VALUES (@full_name, @email, @phone, 'Active');
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS PersonID;
END;
GO

CREATE OR ALTER PROCEDURE RegisterUserAccount
    @person_id INT,
    @password_hash VARCHAR(500),
    @role_name VARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @person_id)
        THROW 50252, 'Person does not exist.', 1;
    IF EXISTS (SELECT 1 FROM User_Account WHERE person_id = @person_id)
        THROW 50253, 'This person already has an account.', 1;
    IF @role_name NOT IN ('System Admin', 'Student', 'GIU Academic', 'Cooperation Coordinator', 'Program Coordinator', 'Partner Professor', 'Topic Provider', 'Company Representative')
        THROW 50254, 'Invalid account role.', 1;
    INSERT INTO User_Account (person_id, password_hash, role_name)
    VALUES (@person_id, @password_hash, @role_name);
    SELECT 'Account registered successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE GetUserAccount
    @email VARCHAR(150)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ua.account_id, ua.person_id, ua.password_hash, ua.role_name, ua.is_active,
           p.full_name, p.email, p.account_status, p.profile_picture_path
    FROM User_Account ua
    INNER JOIN Person p ON p.person_id = ua.person_id
    WHERE p.email = @email;
END;
GO

CREATE OR ALTER PROCEDURE AddGIUAcademic
    @full_name VARCHAR(150),
    @email VARCHAR(150),
    @phone VARCHAR(30),
    @academic_rank VARCHAR(50),
    @dept_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Department WHERE dept_id = @dept_id)
        THROW 50002, 'Department does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email)
        THROW 50255, 'An account with this email already exists.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Person (full_name, email, phone, account_status)
        VALUES (@full_name, @email, @phone, 'Active');
        DECLARE @person_id INT = SCOPE_IDENTITY();
        INSERT INTO GIU_Academic (person_id, academic_rank, dept_id)
        VALUES (@person_id, @academic_rank, @dept_id);
        COMMIT TRANSACTION;
        SELECT @person_id AS NewPersonID, 'GIU academic added successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE AddPartnerProfessor
    @full_name VARCHAR(150),
    @email VARCHAR(150),
    @phone VARCHAR(30),
    @title VARCHAR(50),
    @pdept_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Partner_Department WHERE pdept_id = @pdept_id)
        THROW 50003, 'Partner department does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email)
        THROW 50255, 'An account with this email already exists.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Person (full_name, email, phone, account_status)
        VALUES (@full_name, @email, @phone, 'Active');
        DECLARE @person_id INT = SCOPE_IDENTITY();
        INSERT INTO Partner_Professor (person_id, pdept_id, title)
        VALUES (@person_id, @pdept_id, @title);
        COMMIT TRANSACTION;
        SELECT @person_id AS NewPersonID, 'Partner professor added successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE AddCompanyRep
    @full_name VARCHAR(150),
    @email VARCHAR(150),
    @phone VARCHAR(30),
    @company_name VARCHAR(150),
    @sector VARCHAR(100),
    @position VARCHAR(100),
    @location VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email)
        THROW 50255, 'An account with this email already exists.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Person (full_name, email, phone, account_status)
        VALUES (@full_name, @email, @phone, 'Active');
        DECLARE @person_id INT = SCOPE_IDENTITY();
        INSERT INTO Company_Rep (person_id, company_name, sector, position, location)
        VALUES (@person_id, @company_name, @sector, @position, @location);
        COMMIT TRANSACTION;
        SELECT @person_id AS NewPersonID, 'Company representative added successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE UpdatePersonContact
    @person_id INT,
    @email VARCHAR(150),
    @phone VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @person_id)
        THROW 50004, 'Person does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Person WHERE email = @email AND person_id <> @person_id)
        THROW 50255, 'An account with this email already exists.', 1;
    UPDATE Person SET email = @email, phone = @phone WHERE person_id = @person_id;
    SELECT 'Contact details updated successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE UpdateAccountStatus
    @person_id INT,
    @account_status VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @person_id)
        THROW 50005, 'Person does not exist.', 1;
    IF @account_status NOT IN ('Active', 'Inactive', 'Suspended')
        THROW 50006, 'Invalid account status. Use Active, Inactive or Suspended.', 1;
    UPDATE Person SET account_status = @account_status WHERE person_id = @person_id;
    SELECT 'Account status updated successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE RegisterTopicProvider
    @person_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @person_id)
        THROW 50007, 'Person does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM GIU_Academic WHERE person_id = @person_id)
       AND NOT EXISTS (SELECT 1 FROM Partner_Professor WHERE person_id = @person_id)
       AND NOT EXISTS (SELECT 1 FROM Company_Rep WHERE person_id = @person_id)
        THROW 50008, 'This person cannot be registered as a topic provider.', 1;
    IF EXISTS (SELECT 1 FROM Topic_Provider WHERE person_id = @person_id)
        THROW 50009, 'This person is already a topic provider.', 1;
    INSERT INTO Topic_Provider (person_id) VALUES (@person_id);
    SELECT 'Topic provider registered successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE RegisterInterviewer
    @person_id INT,
    @role VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @person_id)
        THROW 50010, 'Person does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM GIU_Academic WHERE person_id = @person_id)
       AND NOT EXISTS (SELECT 1 FROM Partner_Professor WHERE person_id = @person_id)
       AND NOT EXISTS (SELECT 1 FROM Company_Rep WHERE person_id = @person_id)
        THROW 50011, 'This person cannot be registered as an interviewer.', 1;
    IF EXISTS (SELECT 1 FROM Interviewer WHERE person_id = @person_id)
        THROW 50012, 'This person is already registered as an interviewer.', 1;
    INSERT INTO Interviewer (role, person_id) VALUES (@role, @person_id);
    SELECT SCOPE_IDENTITY() AS NewInterviewerID, 'Interviewer registered successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddFaculty
    @name VARCHAR(150),
    @description VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Faculty WHERE name = @name)
        THROW 50301, 'A faculty with this name already exists.', 1;
    INSERT INTO Faculty (name, description) VALUES (@name, @description);
    SELECT SCOPE_IDENTITY() AS NewFacultyID, 'Faculty added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddDepartment
    @name VARCHAR(150),
    @description VARCHAR(500),
    @faculty_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Faculty WHERE faculty_id = @faculty_id)
        THROW 50013, 'Faculty does not exist.', 1;
    INSERT INTO Department (name, description, faculty_id) VALUES (@name, @description, @faculty_id);
    SELECT SCOPE_IDENTITY() AS NewDepartmentID, 'Department added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddProgram
    @name VARCHAR(150),
    @degree_level VARCHAR(30),
    @total_credit_hours INT,
    @description VARCHAR(500),
    @dept_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Department WHERE dept_id = @dept_id)
        THROW 50014, 'Department does not exist.', 1;
    INSERT INTO Program (name, degree_level, total_credit_hours, description, dept_id)
    VALUES (@name, @degree_level, @total_credit_hours, @description, @dept_id);
    SELECT SCOPE_IDENTITY() AS NewProgramID, 'Program added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE ClassifyProgram
    @program_id INT,
    @field_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50015, 'Program does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Field WHERE field_id = @field_id)
        THROW 50016, 'Field does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Program_Field WHERE program_id = @program_id AND field_id = @field_id)
        THROW 50017, 'This program is already classified under this field.', 1;
    INSERT INTO Program_Field (program_id, field_id) VALUES (@program_id, @field_id);
    SELECT 'Program classified successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddCourse
    @code VARCHAR(20),
    @title VARCHAR(150),
    @credit_hours INT,
    @level INT,
    @program_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50018, 'Program does not exist.', 1;
    INSERT INTO Course (code, title, credit_hours, level, program_id)
    VALUES (@code, @title, @credit_hours, @level, @program_id);
    SELECT SCOPE_IDENTITY() AS NewCourseID, 'Course added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddPrerequisite
    @course_id INT,
    @prereq_course_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @course_id)
        THROW 50019, 'Course does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @prereq_course_id)
        THROW 50020, 'Prerequisite course does not exist.', 1;
    IF @course_id = @prereq_course_id
        THROW 50021, 'A course cannot be its own prerequisite.', 1;
    IF EXISTS (SELECT 1 FROM Prerequisite WHERE course_id = @course_id AND prereq_course_id = @prereq_course_id)
        THROW 50022, 'This prerequisite already exists.', 1;
    INSERT INTO Prerequisite (course_id, prereq_course_id) VALUES (@course_id, @prereq_course_id);
    SELECT 'Prerequisite added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddField
    @name VARCHAR(100),
    @description VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Field WHERE name = @name)
        THROW 50302, 'A field with this name already exists.', 1;
    INSERT INTO Field (name, description) VALUES (@name, @description);
    SELECT SCOPE_IDENTITY() AS NewFieldID, 'Field added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddResearchArea
    @name VARCHAR(150),
    @description VARCHAR(500),
    @field_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Field WHERE field_id = @field_id)
        THROW 50023, 'Field does not exist.', 1;
    INSERT INTO Research_Area (name, description, field_id) VALUES (@name, @description, @field_id);
    SELECT SCOPE_IDENTITY() AS NewResearchAreaID, 'Research area added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddSkill
    @name VARCHAR(100),
    @category VARCHAR(50),
    @description VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM Skill WHERE name = @name)
        THROW 50303, 'A skill with this name already exists.', 1;
    INSERT INTO Skill (name, category, description) VALUES (@name, @category, @description);
    SELECT SCOPE_IDENTITY() AS NewSkillID, 'Skill added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddPartnerUniversity
    @name VARCHAR(150),
    @country VARCHAR(60),
    @city VARCHAR(60),
    @description VARCHAR(500),
    @partnership_status VARCHAR(30),
    @contact_info VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM University WHERE name = @name)
        THROW 50304, 'A university with this name already exists.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO University (name, country, city, description)
        VALUES (@name, @country, @city, @description);
        DECLARE @uni_id INT = SCOPE_IDENTITY();
        INSERT INTO Partner_University (uni_id, partnership_status, contact_info)
        VALUES (@uni_id, @partnership_status, @contact_info);
        COMMIT TRANSACTION;
        SELECT @uni_id AS NewUniversityID, 'Partner university added successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE AddPartnerDepartment
    @name VARCHAR(150),
    @description VARCHAR(500),
    @partner_uni_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Partner_University WHERE uni_id = @partner_uni_id)
        THROW 50024, 'Partner university does not exist.', 1;
    INSERT INTO Partner_Department (name, description, partner_uni_id)
    VALUES (@name, @description, @partner_uni_id);
    SELECT SCOPE_IDENTITY() AS NewPartnerDepartmentID, 'Partner department added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddPartnerProgram
    @name VARCHAR(150),
    @degree_level VARCHAR(100),
    @description VARCHAR(500),
    @pdept_id INT,
    @field_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Partner_Department WHERE pdept_id = @pdept_id)
        THROW 50025, 'Partner department does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Field WHERE field_id = @field_id)
        THROW 50026, 'Academic field does not exist.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Partner_Program (name, degree_level, description, pdept_id)
        VALUES (@name, @degree_level, @description, @pdept_id);
        DECLARE @pprog_id INT = SCOPE_IDENTITY();
        INSERT INTO Partner_Program_Field (pprog_id, field_id) VALUES (@pprog_id, @field_id);
        COMMIT TRANSACTION;
        SELECT @pprog_id AS NewPartnerProgramID, 'Partner program added successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER FUNCTION GetUserStatsByRole ()
RETURNS TABLE
AS
RETURN
(
    SELECT roles.person_role AS [role],
           COUNT(*) AS number_of_persons,
           SUM(CASE WHEN p.account_status = 'Active' THEN 1 ELSE 0 END) AS active_accounts
    FROM Person p
    INNER JOIN (
        SELECT person_id, 'Student' AS person_role FROM Student
        UNION ALL SELECT person_id, 'GIU Academic' FROM GIU_Academic
        UNION ALL SELECT person_id, 'Partner Professor' FROM Partner_Professor
        UNION ALL SELECT person_id, 'Company Representative' FROM Company_Rep
    ) AS roles ON p.person_id = roles.person_id
    GROUP BY roles.person_role
);
GO

CREATE OR ALTER PROCEDURE SendNotification
    @recipient_id INT,
    @message VARCHAR(500),
    @category VARCHAR(30),
    @urgency VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @recipient_id)
        THROW 50027, 'Recipient does not exist.', 1;
    INSERT INTO Notification (message, [timestamp], category, urgency, read_status, recipient_id)
    VALUES (@message, GETDATE(), @category, @urgency, 0, @recipient_id);
    SELECT 'Notification sent successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE CreateMobilityAgreement
    @title VARCHAR(200),
    @scope VARCHAR(500),
    @start_date DATE,
    @end_date DATE,
    @partner_uni_id INT,
    @coordinator_id INT,
    @exchange_terms VARCHAR(500),
    @double_degree_terms VARCHAR(500),
    @seat_quota INT,
    @tuition_arrangement VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Partner_University WHERE uni_id = @partner_uni_id)
        THROW 50028, 'Partner university does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM GIU_Academic WHERE person_id = @coordinator_id)
        THROW 50029, 'Coordinator does not exist or is not a GIU academic.', 1;
    IF @end_date < @start_date
        THROW 50030, 'End date cannot be earlier than start date.', 1;
    IF @seat_quota <= 0
        THROW 50305, 'Seat quota must be greater than zero.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
        VALUES (@title, @scope, @start_date, @end_date, 'Pending', @partner_uni_id, @coordinator_id);
        DECLARE @agreement_id INT = SCOPE_IDENTITY();
        INSERT INTO Mobility_Agreement (agreement_id, exchange_terms, double_degree_terms, seat_quota, tuition_arrangement)
        VALUES (@agreement_id, @exchange_terms, @double_degree_terms, @seat_quota, @tuition_arrangement);
        COMMIT TRANSACTION;
        SELECT @agreement_id AS NewAgreementID, 'Mobility agreement created successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE CreateResearchAgreement
    @title VARCHAR(200),
    @scope VARCHAR(500),
    @start_date DATE,
    @end_date DATE,
    @partner_uni_id INT,
    @coordinator_id INT,
    @ip_terms VARCHAR(500),
    @funding_framework VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Partner_University WHERE uni_id = @partner_uni_id)
        THROW 50031, 'Partner university does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM GIU_Academic WHERE person_id = @coordinator_id)
        THROW 50032, 'Coordinator does not exist or is not a GIU academic.', 1;
    IF @end_date < @start_date
        THROW 50033, 'End date cannot be earlier than start date.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
        VALUES (@title, @scope, @start_date, @end_date, 'Pending', @partner_uni_id, @coordinator_id);
        DECLARE @agreement_id INT = SCOPE_IDENTITY();
        INSERT INTO Research_Agreement (agreement_id, ip_terms, funding_framework)
        VALUES (@agreement_id, @ip_terms, @funding_framework);
        COMMIT TRANSACTION;
        SELECT @agreement_id AS NewAgreementID, 'Research agreement created successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE CreateGeneralMoU
    @title VARCHAR(200),
    @scope VARCHAR(500),
    @start_date DATE,
    @end_date DATE,
    @partner_uni_id INT,
    @coordinator_id INT,
    @intent VARCHAR(500),
    @collab_scope VARCHAR(500),
    @renewal_terms VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Partner_University WHERE uni_id = @partner_uni_id)
        THROW 50034, 'Partner university does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM GIU_Academic WHERE person_id = @coordinator_id)
        THROW 50035, 'Coordinator does not exist or is not a GIU academic.', 1;
    IF @end_date < @start_date
        THROW 50036, 'End date cannot be earlier than start date.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
        VALUES (@title, @scope, @start_date, @end_date, 'Pending', @partner_uni_id, @coordinator_id);
        DECLARE @agreement_id INT = SCOPE_IDENTITY();
        INSERT INTO General_MoU (agreement_id, intent, collab_scope, renewal_terms)
        VALUES (@agreement_id, @intent, @collab_scope, @renewal_terms);
        COMMIT TRANSACTION;
        SELECT @agreement_id AS NewAgreementID, 'General MoU created successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE AddAgreementProgram
    @agreement_id INT,
    @program_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Mobility_Agreement WHERE agreement_id = @agreement_id)
        THROW 50037, 'Mobility agreement does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50038, 'Program does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Mob_Agr_Program WHERE agreement_id = @agreement_id AND program_id = @program_id)
        THROW 50039, 'This program is already linked to this agreement.', 1;
    INSERT INTO Mob_Agr_Program (agreement_id, program_id) VALUES (@agreement_id, @program_id);
    SELECT 'Program added to mobility agreement successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddAgreementSemester
    @agreement_id INT,
    @semester VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Mobility_Agreement WHERE agreement_id = @agreement_id)
        THROW 50040, 'Mobility agreement does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Mob_Agr_Semester WHERE agreement_id = @agreement_id AND semester = @semester)
        THROW 50041, 'This semester is already linked to the agreement.', 1;
    INSERT INTO Mob_Agr_Semester (agreement_id, semester) VALUES (@agreement_id, @semester);
    SELECT 'Semester added to mobility agreement successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddAgreementResearchArea
    @agreement_id INT,
    @area_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Research_Agreement WHERE agreement_id = @agreement_id)
        THROW 50043, 'Research agreement does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Research_Area WHERE area_id = @area_id)
        THROW 50044, 'Research area does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Res_Agr_Area WHERE agreement_id = @agreement_id AND area_id = @area_id)
        THROW 50045, 'This research area is already linked to this agreement.', 1;
    INSERT INTO Res_Agr_Area (agreement_id, area_id) VALUES (@agreement_id, @area_id);
    SELECT 'Research area added to agreement successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE UpdateAgreementStatus
    @agreement_id INT,
    @status VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Cooperation_Agreement WHERE agreement_id = @agreement_id)
        THROW 50046, 'Cooperation agreement does not exist.', 1;
    IF @status NOT IN ('Pending', 'Active', 'Expired', 'Terminated')
        THROW 50047, 'Invalid agreement status. Use Pending, Active, Expired or Terminated.', 1;
    UPDATE Cooperation_Agreement SET status = @status WHERE agreement_id = @agreement_id;
    SELECT 'Agreement status updated successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION GetExpiringAgreements (@days_ahead INT)
RETURNS TABLE
AS
RETURN
(
    SELECT ca.agreement_id,
           ca.title,
           u.name AS partner_university,
           CASE
               WHEN ma.agreement_id IS NOT NULL THEN 'Mobility'
               WHEN ra.agreement_id IS NOT NULL THEN 'Research'
               WHEN gm.agreement_id IS NOT NULL THEN 'General MoU'
           END AS agreement_type,
           ca.end_date,
           DATEDIFF(DAY, CAST(GETDATE() AS DATE), ca.end_date) AS days_remaining
    FROM Cooperation_Agreement ca
    INNER JOIN Partner_University pu ON ca.partner_uni_id = pu.uni_id
    INNER JOIN University u ON pu.uni_id = u.uni_id
    LEFT JOIN Mobility_Agreement ma ON ca.agreement_id = ma.agreement_id
    LEFT JOIN Research_Agreement ra ON ca.agreement_id = ra.agreement_id
    LEFT JOIN General_MoU gm ON ca.agreement_id = gm.agreement_id
    WHERE @days_ahead >= 0
      AND ca.end_date >= CAST(GETDATE() AS DATE)
      AND ca.end_date <= DATEADD(DAY, @days_ahead, CAST(GETDATE() AS DATE))
);
GO

CREATE OR ALTER FUNCTION ViewPartnerHistory (@partner_uni_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT ca.agreement_id, 'Agreement' AS activity_type, ca.title, ca.start_date, ca.end_date, ca.status
    FROM Cooperation_Agreement ca
    WHERE ca.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT ca.agreement_id, 'Opportunity', o.title, o.app_open_date, o.app_close_date, o.status
    FROM Cooperation_Agreement ca
    INNER JOIN Opportunity o ON ca.agreement_id = o.agreement_id
    WHERE ca.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT ca.agreement_id, 'Professor Visit', pv.purpose, pv.start_date, pv.end_date, pv.status
    FROM Cooperation_Agreement ca
    INNER JOIN Professor_Visit pv ON ca.agreement_id = pv.agreement_id
    WHERE ca.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT ca.agreement_id, 'Research Project', rp.title, rp.start_date, rp.end_date, rp.status
    FROM Cooperation_Agreement ca
    INNER JOIN Research_Project rp ON ca.agreement_id = rp.res_agreement_id
    WHERE ca.partner_uni_id = @partner_uni_id
);
GO

CREATE OR ALTER FUNCTION GetAgreementSeatUsage (@agreement_id INT)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @quota INT, @used INT, @pct DECIMAL(10,2);
    SELECT @quota = seat_quota FROM Mobility_Agreement WHERE agreement_id = @agreement_id;
    IF @quota IS NULL OR @quota <= 0
        RETURN 0.00;
    SELECT @used = COUNT(*)
    FROM Application a
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE o.agreement_id = @agreement_id AND a.status = 'Accepted';
    SET @pct = @used * 100.0 / @quota;
    IF @pct > 100 SET @pct = 100;
    RETURN CAST(@pct AS DECIMAL(5,2));
END;
GO

CREATE OR ALTER PROCEDURE ScheduleProfessorVisit
    @partner_prof_id INT,
    @host_faculty_id INT,
    @coordinator_id INT,
    @agreement_id INT,
    @start_date DATE,
    @end_date DATE,
    @purpose VARCHAR(300),
    @travel_arr VARCHAR(300),
    @accommodation_arr VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Partner_Professor WHERE person_id = @partner_prof_id)
        THROW 50048, 'Partner professor does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Faculty WHERE faculty_id = @host_faculty_id)
        THROW 50049, 'Host faculty does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM GIU_Academic WHERE person_id = @coordinator_id)
        THROW 50050, 'Coordinator does not exist or is not a GIU academic.', 1;
    IF @agreement_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Cooperation_Agreement WHERE agreement_id = @agreement_id)
        THROW 50051, 'Cooperation agreement does not exist.', 1;
    IF @end_date < @start_date
        THROW 50052, 'End date cannot be earlier than start date.', 1;
    INSERT INTO Professor_Visit
        (partner_prof_id, host_faculty_id, coordinator_id, agreement_id,
         start_date, end_date, purpose, travel_arr, accommodation_arr, status)
    VALUES
        (@partner_prof_id, @host_faculty_id, @coordinator_id, @agreement_id,
         @start_date, @end_date, @purpose, @travel_arr, @accommodation_arr, 'Scheduled');
    SELECT SCOPE_IDENTITY() AS NewVisitID, 'Professor visit scheduled successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddAgendaItem
    @visit_id INT,
    @activity_type VARCHAR(30),
    @title VARCHAR(200),
    @date_time DATETIME,
    @location VARCHAR(100),
    @audience VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Professor_Visit WHERE visit_id = @visit_id)
        THROW 50053, 'Professor visit does not exist.', 1;
    DECLARE @seq_no INT;
    SELECT @seq_no = ISNULL(MAX(seq_no), 0) + 1 FROM Agenda_Item WHERE visit_id = @visit_id;
    INSERT INTO Agenda_Item (visit_id, seq_no, activity_type, title, date_time, location, audience)
    VALUES (@visit_id, @seq_no, @activity_type, @title, @date_time, @location, @audience);
    SELECT @seq_no AS NewSequenceNumber, 'Agenda item added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE NotifyVisitAgenda
    @visit_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Professor_Visit WHERE visit_id = @visit_id)
        THROW 50054, 'Professor visit does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Agenda_Item WHERE visit_id = @visit_id)
        THROW 50055, 'This visit has no agenda items yet.', 1;
    INSERT INTO Notification (message, [timestamp], category, urgency, read_status, recipient_id)
    SELECT 'The agenda for professor visit ' + CAST(@visit_id AS VARCHAR(10))
           + ' is available. Please review it in the portal.',
           GETDATE(), 'Visit', 'Normal', 0, r.recipient_id
    FROM (SELECT partner_prof_id AS recipient_id FROM Professor_Visit WHERE visit_id = @visit_id
          UNION
          SELECT coordinator_id FROM Professor_Visit WHERE visit_id = @visit_id) AS r;
    SELECT 'Visit agenda notifications sent successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE UpdateVisitStatus
    @visit_id INT,
    @status VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Professor_Visit WHERE visit_id = @visit_id)
        THROW 50056, 'Professor visit does not exist.', 1;
    IF @status NOT IN ('Requested', 'Scheduled', 'In Progress', 'Completed', 'Cancelled')
        THROW 50057, 'Invalid visit status.', 1;
    UPDATE Professor_Visit SET status = @status WHERE visit_id = @visit_id;
    SELECT 'Professor visit status updated successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE CompleteProfessorVisit
    @visit_id INT,
    @follow_up_report VARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Professor_Visit WHERE visit_id = @visit_id)
        THROW 50058, 'Professor visit does not exist.', 1;
    UPDATE Professor_Visit
    SET follow_up_report = @follow_up_report, status = 'Completed'
    WHERE visit_id = @visit_id;
    SELECT 'Professor visit completed successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddVisitOutcome
    @visit_id INT,
    @outcome VARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Professor_Visit WHERE visit_id = @visit_id)
        THROW 50060, 'Professor visit does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Visit_Outcome WHERE visit_id = @visit_id AND outcome = @outcome)
        THROW 50061, 'This outcome has already been recorded for this visit.', 1;
    INSERT INTO Visit_Outcome (visit_id, outcome) VALUES (@visit_id, @outcome);
    SELECT 'Visit outcome recorded successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION ViewVisitsInPeriod (@start_date DATE, @end_date DATE)
RETURNS TABLE
AS
RETURN
(
    SELECT pv.visit_id,
           p.full_name AS professor_name,
           u.name AS partner_university,
           f.name AS host_faculty,
           pv.start_date,
           pv.end_date,
           pv.status,
           COUNT(ai.seq_no) AS number_of_agenda_items
    FROM Professor_Visit pv
    INNER JOIN Partner_Professor pp ON pv.partner_prof_id = pp.person_id
    INNER JOIN Person p ON pp.person_id = p.person_id
    INNER JOIN Partner_Department pd ON pp.pdept_id = pd.pdept_id
    INNER JOIN University u ON pd.partner_uni_id = u.uni_id
    INNER JOIN Faculty f ON pv.host_faculty_id = f.faculty_id
    LEFT JOIN Agenda_Item ai ON pv.visit_id = ai.visit_id
    WHERE pv.start_date >= @start_date
      AND pv.start_date <= @end_date
    GROUP BY pv.visit_id, p.full_name, u.name, f.name, pv.start_date, pv.end_date, pv.status
);
GO

CREATE OR ALTER FUNCTION GetFacultyDashboard (@faculty_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT f.faculty_id,
           f.name AS faculty_name,
           (SELECT COUNT(DISTINCT s.person_id)
            FROM Student s
            INNER JOIN Program pr ON s.program_id = pr.program_id
            INNER JOIN Department d ON pr.dept_id = d.dept_id
            WHERE d.faculty_id = f.faculty_id) AS number_of_students,
           (SELECT COUNT(DISTINCT a.app_id)
            FROM Application a
            INNER JOIN Student s ON a.student_id = s.person_id
            INNER JOIN Program pr ON s.program_id = pr.program_id
            INNER JOIN Department d ON pr.dept_id = d.dept_id
            WHERE d.faculty_id = f.faculty_id) AS number_of_applications,
           (SELECT COUNT(DISTINCT a.app_id)
            FROM Application a
            INNER JOIN Student s ON a.student_id = s.person_id
            INNER JOIN Program pr ON s.program_id = pr.program_id
            INNER JOIN Department d ON pr.dept_id = d.dept_id
            WHERE d.faculty_id = f.faculty_id AND a.status = 'Accepted') AS accepted_applications,
           (SELECT COUNT(DISTINCT pt.part_id)
            FROM Participation pt
            INNER JOIN Application a ON pt.app_id = a.app_id
            INNER JOIN Student s ON a.student_id = s.person_id
            INNER JOIN Program pr ON s.program_id = pr.program_id
            INNER JOIN Department d ON pr.dept_id = d.dept_id
            WHERE d.faculty_id = f.faculty_id AND pt.status IN ('Planned', 'Confirmed')) AS active_participations,
           (SELECT COUNT(*) FROM Professor_Visit pv WHERE pv.host_faculty_id = f.faculty_id) AS professor_visits,
           (SELECT COUNT(DISTINCT gp.project_id)
            FROM GIU_Participates gp
            INNER JOIN GIU_Academic ga ON gp.academic_id = ga.person_id
            INNER JOIN Department d ON ga.dept_id = d.dept_id
            WHERE d.faculty_id = f.faculty_id) AS research_projects
    FROM Faculty f
    WHERE f.faculty_id = @faculty_id
);
GO

CREATE OR ALTER FUNCTION GetPartnerDashboard ()
RETURNS TABLE
AS
RETURN
(
    SELECT u.uni_id,
           u.name AS university_name,
           u.country,
           u.city,
           (SELECT COUNT(*) FROM Cooperation_Agreement ca
            WHERE ca.partner_uni_id = pu.uni_id AND ca.status = 'Active') AS active_agreements,
           (SELECT COUNT(*) FROM Opportunity o
            INNER JOIN Cooperation_Agreement ca ON o.agreement_id = ca.agreement_id
            WHERE ca.partner_uni_id = pu.uni_id) AS number_of_opportunities,
           (SELECT COUNT(DISTINCT a.student_id) FROM Application a
            INNER JOIN Opportunity o ON a.opp_id = o.opp_id
            INNER JOIN Cooperation_Agreement ca ON o.agreement_id = ca.agreement_id
            WHERE ca.partner_uni_id = pu.uni_id AND a.status = 'Accepted') AS accepted_students,
           (SELECT COUNT(*) FROM Professor_Visit pv
            INNER JOIN Cooperation_Agreement ca ON pv.agreement_id = ca.agreement_id
            WHERE ca.partner_uni_id = pu.uni_id) AS professor_visits,
           (SELECT COUNT(*) FROM Research_Project rp
            INNER JOIN Cooperation_Agreement ca ON rp.res_agreement_id = ca.agreement_id
            WHERE ca.partner_uni_id = pu.uni_id) AS research_projects
    FROM Partner_University pu
    INNER JOIN University u ON pu.uni_id = u.uni_id
);
GO

CREATE OR ALTER FUNCTION GetTopPartners (@top_n INT)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (CASE WHEN @top_n > 0 THEN @top_n ELSE 0 END)
           u.uni_id,
           u.name AS university_name,
           u.country,
           COUNT(DISTINCT a.student_id) AS accepted_students
    FROM Partner_University pu
    INNER JOIN University u ON pu.uni_id = u.uni_id
    LEFT JOIN Cooperation_Agreement ca ON pu.uni_id = ca.partner_uni_id
    LEFT JOIN Opportunity o ON ca.agreement_id = o.agreement_id
    LEFT JOIN Application a ON o.opp_id = a.opp_id AND a.status = 'Accepted'
    GROUP BY u.uni_id, u.name, u.country
    ORDER BY COUNT(DISTINCT a.student_id) DESC, u.name ASC
);
GO

CREATE OR ALTER FUNCTION RankPartnersByActivity ()
RETURNS TABLE
AS
RETURN
(
    SELECT u.uni_id,
           u.name AS university_name,
           COUNT(DISTINCT act.activity_id) AS total_activities,
           RANK() OVER (ORDER BY COUNT(DISTINCT act.activity_id) DESC) AS activity_rank
    FROM Partner_University pu
    INNER JOIN University u ON pu.uni_id = u.uni_id
    LEFT JOIN Cooperation_Agreement ca ON pu.uni_id = ca.partner_uni_id
    LEFT JOIN (
        SELECT agreement_id, 'O' + CAST(opp_id AS VARCHAR(20)) AS activity_id FROM Opportunity
        UNION ALL
        SELECT agreement_id, 'V' + CAST(visit_id AS VARCHAR(20)) FROM Professor_Visit
        UNION ALL
        SELECT res_agreement_id, 'P' + CAST(project_id AS VARCHAR(20)) FROM Research_Project
    ) act ON ca.agreement_id = act.agreement_id
    GROUP BY u.uni_id, u.name
);
GO

CREATE OR ALTER FUNCTION GetMobilityTrend ()
RETURNS TABLE
AS
RETURN
(
    SELECT YEAR(p.start_date) AS [year],
           COUNT(DISTINCT m.part_id) AS number_of_mobilities,
           COUNT(DISTINCT m.part_id)
               - LAG(COUNT(DISTINCT m.part_id)) OVER (ORDER BY YEAR(p.start_date)) AS change_from_previous_year
    FROM Mobility m
    INNER JOIN Participation p ON m.part_id = p.part_id
    WHERE p.start_date IS NOT NULL
    GROUP BY YEAR(p.start_date)
);
GO

CREATE OR ALTER FUNCTION GetRemainingCapacity (@opp_id INT)
RETURNS INT
AS
BEGIN
    DECLARE @capacity INT, @accepted INT;
    SELECT @capacity = capacity FROM Opportunity WHERE opp_id = @opp_id;
    IF @capacity IS NULL RETURN 0;
    SELECT @accepted = COUNT(*) FROM Application WHERE opp_id = @opp_id AND status = 'Accepted';
    RETURN CASE WHEN @capacity - @accepted < 0 THEN 0 ELSE @capacity - @accepted END;
END;
GO

CREATE OR ALTER FUNCTION CheckEligibility (@student_id INT, @opp_id INT)
RETURNS BIT
AS
BEGIN
    DECLARE @eligible BIT = 1;
    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id) RETURN 0;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id) RETURN 0;
    IF NOT EXISTS (SELECT 1
                   FROM Opp_Eligible_Program oep
                   INNER JOIN Student s ON oep.program_id = s.program_id
                   WHERE oep.opp_id = @opp_id AND s.person_id = @student_id)
        SET @eligible = 0;
    IF EXISTS (SELECT 1 FROM Opp_Prereq_Course opc
               WHERE opc.opp_id = @opp_id
                 AND NOT EXISTS (SELECT 1 FROM Completed_Course cc
                                 WHERE cc.student_id = @student_id AND cc.course_id = opc.course_id))
        SET @eligible = 0;
    IF EXISTS (SELECT 1 FROM Opp_Skill os
               WHERE os.opp_id = @opp_id
                 AND NOT EXISTS (SELECT 1 FROM Student_Skill ss
                                 WHERE ss.student_id = @student_id AND ss.skill_id = os.skill_id))
        SET @eligible = 0;
    RETURN @eligible;
END;
GO

CREATE OR ALTER PROCEDURE CreateShortProgram
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @app_open_date DATE,
    @app_close_date DATE,
    @capacity INT,
    @location_mode VARCHAR(30),
    @agreement_id INT,
    @duration VARCHAR(50),
    @location VARCHAR(100),
    @hosting_arrangements VARCHAR(300),
    @host_uni_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF @agreement_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Cooperation_Agreement WHERE agreement_id = @agreement_id)
        THROW 50062, 'Cooperation agreement does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM University WHERE uni_id = @host_uni_id)
        THROW 50063, 'Host university does not exist.', 1;
    IF @app_close_date < @app_open_date
        THROW 50064, 'Application closing date cannot be earlier than opening date.', 1;
    IF @capacity <= 0
        THROW 50065, 'Capacity must be greater than zero.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Opportunity (title, description, type, status, app_open_date, app_close_date, capacity, location_mode, agreement_id)
        VALUES (@title, @description, 'Short Program', 'Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);
        DECLARE @opp_id INT = SCOPE_IDENTITY();
        INSERT INTO Short_Program (opp_id, duration, location, hosting_arrangements, host_uni_id)
        VALUES (@opp_id, @duration, @location, @hosting_arrangements, @host_uni_id);
        COMMIT TRANSACTION;
        SELECT @opp_id AS NewOpportunityID, 'Short program created successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE CreateMobilityProgram
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @app_open_date DATE,
    @app_close_date DATE,
    @capacity INT,
    @location_mode VARCHAR(30),
    @agreement_id INT,
    @mobility_type VARCHAR(50),
    @duration VARCHAR(50),
    @sending_uni_id INT,
    @host_uni_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF @agreement_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Cooperation_Agreement WHERE agreement_id = @agreement_id)
        THROW 50066, 'Cooperation agreement does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM University WHERE uni_id = @sending_uni_id)
        THROW 50067, 'Sending university does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM University WHERE uni_id = @host_uni_id)
        THROW 50068, 'Host university does not exist.', 1;
    IF @app_close_date < @app_open_date
        THROW 50069, 'Application closing date cannot be earlier than opening date.', 1;
    IF @capacity <= 0
        THROW 50070, 'Capacity must be greater than zero.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Opportunity (title, description, type, status, app_open_date, app_close_date, capacity, location_mode, agreement_id)
        VALUES (@title, @description, 'Mobility', 'Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);
        DECLARE @opp_id INT = SCOPE_IDENTITY();
        INSERT INTO Mobility_Program (opp_id, mobility_type, duration, sending_uni_id, host_uni_id)
        VALUES (@opp_id, @mobility_type, @duration, @sending_uni_id, @host_uni_id);
        COMMIT TRANSACTION;
        SELECT @opp_id AS NewOpportunityID, 'Mobility program created successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE AddOpportunityField
    @opp_id INT,
    @field_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50071, 'Opportunity does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Field WHERE field_id = @field_id)
        THROW 50072, 'Field does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Opp_Field WHERE opp_id = @opp_id AND field_id = @field_id)
        THROW 50073, 'This field is already linked to the opportunity.', 1;
    INSERT INTO Opp_Field (opp_id, field_id) VALUES (@opp_id, @field_id);
    SELECT 'Field added to opportunity successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddEligibleProgram
    @opp_id INT,
    @program_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50074, 'Opportunity does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50075, 'Program does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Opp_Eligible_Program WHERE opp_id = @opp_id AND program_id = @program_id)
        THROW 50076, 'This program is already linked to the opportunity.', 1;
    INSERT INTO Opp_Eligible_Program (opp_id, program_id) VALUES (@opp_id, @program_id);
    SELECT 'Eligible program added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddOpportunityPrerequisite
    @opp_id INT,
    @course_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50077, 'Opportunity does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @course_id)
        THROW 50078, 'Course does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Opp_Prereq_Course WHERE opp_id = @opp_id AND course_id = @course_id)
        THROW 50079, 'This prerequisite is already linked to the opportunity.', 1;
    INSERT INTO Opp_Prereq_Course (opp_id, course_id) VALUES (@opp_id, @course_id);
    SELECT 'Opportunity prerequisite added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddRequiredSkill
    @opp_id INT,
    @skill_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50080, 'Opportunity does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Skill WHERE skill_id = @skill_id)
        THROW 50081, 'Skill does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Opp_Skill WHERE opp_id = @opp_id AND skill_id = @skill_id)
        THROW 50082, 'This skill is already linked to the opportunity.', 1;
    INSERT INTO Opp_Skill (opp_id, skill_id) VALUES (@opp_id, @skill_id);
    SELECT 'Required skill added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddLanguageRequirement
    @opp_id INT,
    @language_req VARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50083, 'Opportunity does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Opp_Language_Req WHERE opp_id = @opp_id AND language_req = @language_req)
        THROW 50084, 'This language requirement already exists.', 1;
    INSERT INTO Opp_Language_Req (opp_id, language_req) VALUES (@opp_id, @language_req);
    SELECT 'Language requirement added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddRelevantDate
    @opp_id INT,
    @relevant_date DATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50085, 'Opportunity does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Opp_Relevant_Date WHERE opp_id = @opp_id AND relevant_date = @relevant_date)
        THROW 50086, 'This relevant date already exists for the opportunity.', 1;
    INSERT INTO Opp_Relevant_Date (opp_id, relevant_date) VALUES (@opp_id, @relevant_date);
    SELECT 'Relevant date added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE UpdateOpportunityStatus
    @opp_id INT,
    @status VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50087, 'Opportunity does not exist.', 1;
    IF @status NOT IN ('Open', 'Closed', 'Cancelled')
        THROW 50134, 'Invalid opportunity status. Use Open, Closed or Cancelled.', 1;
    UPDATE Opportunity SET status = @status WHERE opp_id = @opp_id;
    SELECT 'Opportunity status updated successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION ViewOpportunityApplications (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT a.app_id,
           p.full_name AS student_name,
           pr.name AS program_name,
           s.gpa,
           a.app_date AS application_date,
           a.status,
           (SELECT COUNT(*) FROM Application_Document ad WHERE ad.app_id = a.app_id) AS uploaded_documents_count
    FROM Application a
    INNER JOIN Student s ON a.student_id = s.person_id
    INNER JOIN Person p ON s.person_id = p.person_id
    INNER JOIN Program pr ON s.program_id = pr.program_id
    WHERE a.opp_id = @opp_id
);
GO

CREATE OR ALTER PROCEDURE ScheduleInterview
    @app_id INT,
    @date DATE,
    @time TIME,
    @location_mode VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Application WHERE app_id = @app_id)
        THROW 50088, 'Application does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Application WHERE app_id = @app_id AND status = 'Pending')
        THROW 50309, 'Interviews can only be scheduled for pending applications.', 1;
    IF @date < CAST(GETDATE() AS DATE)
        THROW 50310, 'The interview date cannot be in the past.', 1;
    IF EXISTS (SELECT 1 FROM Interview WHERE app_id = @app_id AND [date] = @date AND [time] = @time)
        THROW 50311, 'This application already has an interview at that date and time.', 1;
    INSERT INTO Interview ([date], [time], location_mode, app_id)
    VALUES (@date, @time, @location_mode, @app_id);
    SELECT SCOPE_IDENTITY() AS NewInterviewID, 'Interview scheduled successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AssignInterviewer
    @interview_id INT,
    @interviewer_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Interview WHERE interview_id = @interview_id)
        THROW 50089, 'Interview does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Interviewer WHERE interviewer_id = @interviewer_id)
        THROW 50090, 'Interviewer does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Conducts_Interview WHERE interview_id = @interview_id AND interviewer_id = @interviewer_id)
        THROW 50306, 'This interviewer is already assigned to the interview.', 1;
    INSERT INTO Conducts_Interview (interviewer_id, interview_id) VALUES (@interviewer_id, @interview_id);
    SELECT 'Interviewer assigned successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE DecideApplication
    @app_id INT,
    @status VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @opp_id INT, @student_id INT, @current_status VARCHAR(50);
    SELECT @opp_id = opp_id, @student_id = student_id, @current_status = status
    FROM Application WHERE app_id = @app_id;

    IF @opp_id IS NULL
        THROW 50110, 'Application does not exist.', 1;
    IF @status NOT IN ('Accepted', 'Rejected')
        THROW 50111, 'Status must be Accepted or Rejected.', 1;
    IF @current_status <> 'Pending'
        THROW 50112, 'Only pending applications can be decided.', 1;

    IF @status = 'Accepted'
    BEGIN
        IF dbo.GetRemainingCapacity(@opp_id) <= 0
            THROW 50113, 'Acceptance refused: the opportunity is full.', 1;
        IF EXISTS (SELECT 1 FROM Thesis_Topic WHERE opp_id = @opp_id)
           AND EXISTS (SELECT 1
                       FROM Application a2
                       INNER JOIN Thesis_Topic t2 ON a2.opp_id = t2.opp_id
                       WHERE a2.student_id = @student_id AND a2.status = 'Accepted')
            THROW 50114, 'Acceptance refused: the student already holds an accepted thesis.', 1;
    END;

    UPDATE Application
    SET status = @status, decision_date = CAST(GETDATE() AS DATE)
    WHERE app_id = @app_id;

    SELECT 'Application ' + LOWER(@status) + ' successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE CreateParticipation
    @app_id INT,
    @start_date DATE,
    @end_date DATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @opp_id INT, @app_status VARCHAR(50);
    SELECT @opp_id = opp_id, @app_status = status FROM Application WHERE app_id = @app_id;

    IF @opp_id IS NULL
        THROW 50120, 'Application does not exist.', 1;
    IF @app_status <> 'Accepted'
        THROW 50121, 'A participation can only be created for an accepted application.', 1;
    IF @end_date < @start_date
        THROW 50122, 'End date cannot be earlier than start date.', 1;
    IF EXISTS (SELECT 1 FROM Participation WHERE app_id = @app_id)
        THROW 50123, 'A participation already exists for this application.', 1;

    DECLARE @is_mobility BIT = CASE WHEN EXISTS (SELECT 1 FROM Mobility_Program WHERE opp_id = @opp_id) THEN 1 ELSE 0 END;
    DECLARE @is_short BIT = CASE WHEN EXISTS (SELECT 1 FROM Short_Program WHERE opp_id = @opp_id) THEN 1 ELSE 0 END;
    IF @is_mobility = 0 AND @is_short = 0
        THROW 50124, 'This opportunity type has no participation record.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Participation (status, start_date, end_date, app_id)
        VALUES ('Planned', @start_date, @end_date, @app_id);
        DECLARE @part_id INT = SCOPE_IDENTITY();
        IF @is_mobility = 1
            INSERT INTO Mobility (part_id, pre_travel_status, during_status, post_status, final_outcome, host_uni_id)
            SELECT @part_id, 'Not Started', 'Not Started', 'Not Started', NULL, host_uni_id
            FROM Mobility_Program WHERE opp_id = @opp_id;
        ELSE
            INSERT INTO Program_Participation (part_id, payment_status, visa_status, travel_status)
            VALUES (@part_id, 'Pending', 'Not Started', 'Not Started');
        COMMIT TRANSACTION;
        SELECT @part_id AS NewParticipationID, 'Participation created successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE UpdateMobilityStatus
    @part_id INT,
    @pre_travel_status VARCHAR(50),
    @during_status VARCHAR(50),
    @post_status VARCHAR(50),
    @final_outcome VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Mobility WHERE part_id = @part_id)
        THROW 50091, 'Mobility participation does not exist.', 1;
    UPDATE Mobility
    SET pre_travel_status = @pre_travel_status,
        during_status = @during_status,
        post_status = @post_status,
        final_outcome = @final_outcome
    WHERE part_id = @part_id;
    SELECT 'Mobility status updated successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE UpdateProgramParticipation
    @part_id INT,
    @payment_status VARCHAR(30),
    @visa_status VARCHAR(30),
    @travel_status VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Program_Participation WHERE part_id = @part_id)
        THROW 50092, 'Program participation does not exist.', 1;
    UPDATE Program_Participation
    SET payment_status = @payment_status,
        visa_status = @visa_status,
        travel_status = @travel_status
    WHERE part_id = @part_id;
    SELECT 'Program participation updated successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE RecordCourseEquivalency
    @part_id INT,
    @host_course_title VARCHAR(150),
    @host_credits DECIMAL(4,1),
    @transferred_credits DECIMAL(4,1),
    @giu_course_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Mobility WHERE part_id = @part_id)
        THROW 50093, 'Mobility record does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @giu_course_id)
        THROW 50094, 'GIU course does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Course_Equivalency WHERE part_id = @part_id AND host_course_title = @host_course_title)
        THROW 50133, 'This host course is already recorded for this mobility.', 1;
    INSERT INTO Course_Equivalency (part_id, host_course_title, host_credits, transferred_credits, approval_status, giu_course_id)
    VALUES (@part_id, @host_course_title, @host_credits, @transferred_credits, 'Pending', @giu_course_id);
    SELECT 'Course equivalency recorded successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE DecideCourseEquivalency
    @part_id INT,
    @host_course_title VARCHAR(150),
    @approval_status VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Course_Equivalency WHERE part_id = @part_id AND host_course_title = @host_course_title)
        THROW 50095, 'Course equivalency record does not exist.', 1;
    IF @approval_status NOT IN ('Approved', 'Rejected')
        THROW 50135, 'Approval status must be Approved or Rejected.', 1;
    UPDATE Course_Equivalency SET approval_status = @approval_status
    WHERE part_id = @part_id AND host_course_title = @host_course_title;
    SELECT 'Course equivalency decision updated successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION GetTransferredCredits (@part_id INT)
RETURNS DECIMAL(5,1)
AS
BEGIN
    DECLARE @total DECIMAL(5,1);
    SELECT @total = ISNULL(SUM(transferred_credits), 0)
    FROM Course_Equivalency
    WHERE part_id = @part_id AND approval_status = 'Approved';
    RETURN @total;
END;
GO

CREATE OR ALTER PROCEDURE LinkFundingToMobility
    @fund_id INT,
    @part_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Funding_Opportunity WHERE fund_id = @fund_id)
        THROW 50096, 'Funding opportunity does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Mobility WHERE part_id = @part_id)
        THROW 50097, 'Mobility participation does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Fund_Supports_Mobility WHERE fund_id = @fund_id AND part_id = @part_id)
        THROW 50307, 'This funding is already linked to this mobility.', 1;
    INSERT INTO Fund_Supports_Mobility (fund_id, part_id) VALUES (@fund_id, @part_id);
    SELECT 'Funding linked to mobility successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION GetOpportunityFillRates ()
RETURNS TABLE
AS
RETURN
(
    SELECT o.opp_id,
           o.title,
           o.type,
           o.capacity,
           COUNT(a.app_id) AS accepted_applications,
           CAST(CASE WHEN o.capacity > 0 THEN COUNT(a.app_id) * 100.0 / o.capacity ELSE 0 END AS DECIMAL(5,2)) AS fill_percentage
    FROM Opportunity o
    LEFT JOIN Application a ON o.opp_id = a.opp_id AND a.status = 'Accepted'
    WHERE o.status = 'Open'
    GROUP BY o.opp_id, o.title, o.type, o.capacity
);
GO

CREATE OR ALTER FUNCTION GetApplicationStatsByType ()
RETURNS TABLE
AS
RETURN
(
    SELECT o.type AS opportunity_type,
           SUM(CASE WHEN a.status = 'Pending' THEN 1 ELSE 0 END) AS pending_applications,
           SUM(CASE WHEN a.status = 'Accepted' THEN 1 ELSE 0 END) AS accepted_applications,
           SUM(CASE WHEN a.status = 'Rejected' THEN 1 ELSE 0 END) AS rejected_applications
    FROM Opportunity o
    LEFT JOIN Application a ON o.opp_id = a.opp_id
    GROUP BY o.type
);
GO

CREATE OR ALTER PROCEDURE NotifyUpcomingDeadlines
    @days_ahead INT
AS
BEGIN
    SET NOCOUNT ON;
    IF @days_ahead < 0
        THROW 50098, 'Days ahead cannot be negative.', 1;

    INSERT INTO Notification (message, [timestamp], category, urgency, read_status, recipient_id)
    SELECT DISTINCT
           'Reminder: The application deadline for "' + o.title + '" is on '
               + CONVERT(VARCHAR(10), o.app_close_date, 120) + '.',
           GETDATE(), 'Deadline', 'High', 0, s.person_id
    FROM Opportunity o
    INNER JOIN Opp_Eligible_Program oep ON o.opp_id = oep.opp_id
    INNER JOIN Student s ON oep.program_id = s.program_id
    WHERE o.status = 'Open'
      AND o.app_close_date >= CAST(GETDATE() AS DATE)
      AND o.app_close_date <= DATEADD(DAY, @days_ahead, CAST(GETDATE() AS DATE))
      AND dbo.CheckEligibility(s.person_id, o.opp_id) = 1
      AND NOT EXISTS (SELECT 1 FROM Application a WHERE a.opp_id = o.opp_id AND a.student_id = s.person_id);

    SELECT @@ROWCOUNT AS NotificationsSent, 'Upcoming deadline notifications sent successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE DeclareResearchInterest
    @academic_id INT,
    @area_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM GIU_Academic WHERE person_id = @academic_id)
        THROW 50099, 'GIU academic does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Research_Area WHERE area_id = @area_id)
        THROW 50100, 'Research area does not exist.', 1;
    IF EXISTS (SELECT 1 FROM GIU_Interest WHERE academic_id = @academic_id AND area_id = @area_id)
        THROW 50101, 'This research interest is already declared.', 1;
    INSERT INTO GIU_Interest (academic_id, area_id) VALUES (@academic_id, @area_id);
    SELECT 'Research interest declared successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE RemoveResearchInterest
    @academic_id INT,
    @area_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM GIU_Interest WHERE academic_id = @academic_id AND area_id = @area_id)
        THROW 50102, 'This research interest does not exist.', 1;
    DELETE FROM GIU_Interest WHERE academic_id = @academic_id AND area_id = @area_id;
    SELECT 'Research interest removed successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION ViewSupervisedTopics (@supervisor_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.opp_id,
           o.title AS topic,
           COALESCE(cp.full_name, 'No co-supervisor') AS co_supervisor,
           o.capacity,
           COUNT(a.app_id) AS number_of_applications,
           SUM(CASE WHEN a.status = 'Accepted' THEN 1 ELSE 0 END) AS accepted_students
    FROM Thesis_Topic tt
    INNER JOIN Opportunity o ON tt.opp_id = o.opp_id
    LEFT JOIN Person cp ON tt.co_supervisor_id = cp.person_id
    LEFT JOIN Application a ON o.opp_id = a.opp_id
    WHERE tt.supervisor_id = @supervisor_id
    GROUP BY o.opp_id, o.title, cp.full_name, o.capacity
);
GO

CREATE OR ALTER FUNCTION FindPartnerCollaborators (@academic_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT pp.person_id AS partner_prof_id,
           p.full_name AS partner_professor,
           u.name AS partner_university,
           COUNT(DISTINCT gi.area_id) AS shared_research_areas
    FROM GIU_Interest gi
    INNER JOIN PP_Interest ppi ON gi.area_id = ppi.area_id
    INNER JOIN Partner_Professor pp ON ppi.partner_prof_id = pp.person_id
    INNER JOIN Person p ON pp.person_id = p.person_id
    INNER JOIN Partner_Department pd ON pp.pdept_id = pd.pdept_id
    INNER JOIN University u ON pd.partner_uni_id = u.uni_id
    WHERE gi.academic_id = @academic_id
    GROUP BY pp.person_id, p.full_name, u.name
);
GO

CREATE OR ALTER FUNCTION FindCoSupervisors (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT pp.person_id AS partner_prof_id,
           p.full_name AS partner_professor,
           u.name AS partner_university,
           COUNT(DISTINCT ta.area_id) AS shared_research_areas,
           RANK() OVER (ORDER BY COUNT(DISTINCT ta.area_id) DESC) AS rank_no
    FROM Thesis_Area ta
    INNER JOIN PP_Interest ppi ON ta.area_id = ppi.area_id
    INNER JOIN Partner_Professor pp ON ppi.partner_prof_id = pp.person_id
    INNER JOIN Person p ON pp.person_id = p.person_id
    INNER JOIN Partner_Department pd ON pp.pdept_id = pd.pdept_id
    INNER JOIN University u ON pd.partner_uni_id = u.uni_id
    WHERE ta.opp_id = @opp_id
    GROUP BY pp.person_id, p.full_name, u.name
);
GO

CREATE OR ALTER FUNCTION ViewTopicApplicants (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT a.app_id,
           p.full_name AS applicant,
           pr.name AS program,
           s.gpa,
           s.language_level,
           a.status AS application_status,
           COUNT(DISTINCT ss.skill_id) AS required_skills_they_have
    FROM Thesis_Topic tt
    INNER JOIN Application a ON tt.opp_id = a.opp_id
    INNER JOIN Student s ON a.student_id = s.person_id
    INNER JOIN Person p ON s.person_id = p.person_id
    INNER JOIN Program pr ON s.program_id = pr.program_id
    LEFT JOIN Opp_Skill os ON tt.opp_id = os.opp_id
    LEFT JOIN Student_Skill ss ON s.person_id = ss.student_id AND os.skill_id = ss.skill_id
    WHERE tt.opp_id = @opp_id
    GROUP BY a.app_id, p.full_name, pr.name, s.gpa, s.language_level, a.status
);
GO

CREATE OR ALTER PROCEDURE EvaluateInterview
    @interview_id INT,
    @outcome VARCHAR(50),
    @notes VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Interview WHERE interview_id = @interview_id)
        THROW 50103, 'Interview does not exist.', 1;
    UPDATE Interview SET outcome = @outcome, notes = @notes WHERE interview_id = @interview_id;
    SELECT 'Interview evaluation recorded successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE CreateResearchProject
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @start_date DATE,
    @end_date DATE,
    @res_agreement_id INT,
    @academic_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM GIU_Academic WHERE person_id = @academic_id)
        THROW 50130, 'GIU academic does not exist.', 1;
    IF @res_agreement_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Research_Agreement WHERE agreement_id = @res_agreement_id)
        THROW 50131, 'Research agreement does not exist.', 1;
    IF @end_date < @start_date
        THROW 50132, 'End date cannot be earlier than start date.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Research_Project (title, description, status, start_date, end_date, res_agreement_id)
        VALUES (@title, @description, 'Planned', @start_date, @end_date, @res_agreement_id);
        DECLARE @project_id INT = SCOPE_IDENTITY();
        INSERT INTO GIU_Participates (academic_id, project_id, role)
        VALUES (@academic_id, @project_id, 'Principal Investigator');
        COMMIT TRANSACTION;
        SELECT @project_id AS NewProjectID, 'Research project created successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE AddProjectArea
    @project_id INT,
    @area_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Research_Project WHERE project_id = @project_id)
        THROW 50104, 'Research project does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Research_Area WHERE area_id = @area_id)
        THROW 50105, 'Research area does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Project_Area WHERE project_id = @project_id AND area_id = @area_id)
        THROW 50106, 'This research area is already linked to the project.', 1;
    INSERT INTO Project_Area (project_id, area_id) VALUES (@project_id, @area_id);
    SELECT 'Research area linked to project successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddGIUParticipant
    @academic_id INT,
    @project_id INT,
    @role VARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM GIU_Academic WHERE person_id = @academic_id)
        THROW 50107, 'GIU academic does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Research_Project WHERE project_id = @project_id)
        THROW 50108, 'Research project does not exist.', 1;
    IF EXISTS (SELECT 1 FROM GIU_Participates WHERE academic_id = @academic_id AND project_id = @project_id)
        THROW 50109, 'This academic already participates in the project.', 1;
    INSERT INTO GIU_Participates (academic_id, project_id, role) VALUES (@academic_id, @project_id, @role);
    SELECT 'GIU academic added to the project successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddProjectDeadline
    @project_id INT,
    @deadline DATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Research_Project WHERE project_id = @project_id)
        THROW 50143, 'Research project does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Project_Deadline WHERE project_id = @project_id AND deadline = @deadline)
        THROW 50144, 'This deadline already exists for the project.', 1;
    INSERT INTO Project_Deadline (project_id, deadline) VALUES (@project_id, @deadline);
    SELECT 'Project deadline added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE RecordResearchOutput
    @project_id INT,
    @type VARCHAR(30),
    @title VARCHAR(200),
    @date DATE,
    @reference VARCHAR(200),
    @status VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Research_Project WHERE project_id = @project_id)
        THROW 50145, 'Research project does not exist.', 1;
    INSERT INTO Research_Output (type, title, [date], reference, status, project_id)
    VALUES (@type, @title, @date, @reference, @status, @project_id);
    SELECT SCOPE_IDENTITY() AS NewOutputID, 'Research output recorded successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE LinkProjectToFunding
    @project_id INT,
    @fund_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Research_Project WHERE project_id = @project_id)
        THROW 50140, 'Research project does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Funding_Opportunity WHERE fund_id = @fund_id)
        THROW 50141, 'Funding opportunity does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Project_Targets_Fund WHERE project_id = @project_id AND fund_id = @fund_id)
        THROW 50142, 'This project already targets this funding opportunity.', 1;
    INSERT INTO Project_Targets_Fund (project_id, fund_id) VALUES (@project_id, @fund_id);
    SELECT 'Project linked to funding opportunity successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION ViewProjectOutputs (@project_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (100) PERCENT
           ro.output_id, ro.type, ro.title, ro.[date], ro.reference, ro.status
    FROM Research_Output ro
    WHERE ro.project_id = @project_id
    ORDER BY ro.[date]
);
GO

CREATE OR ALTER FUNCTION GetMyProjectDeadlines (@academic_id INT, @days_ahead INT)
RETURNS TABLE
AS
RETURN
(
    SELECT rp.project_id,
           rp.title AS project,
           pd.deadline,
           DATEDIFF(DAY, CAST(GETDATE() AS DATE), pd.deadline) AS days_remaining
    FROM GIU_Participates gp
    INNER JOIN Research_Project rp ON gp.project_id = rp.project_id
    INNER JOIN Project_Deadline pd ON rp.project_id = pd.project_id
    WHERE gp.academic_id = @academic_id
      AND pd.deadline >= CAST(GETDATE() AS DATE)
      AND pd.deadline <= DATEADD(DAY, @days_ahead, CAST(GETDATE() AS DATE))
);
GO

CREATE OR ALTER FUNCTION ViewMyCoordinatedVisits (@coordinator_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT pv.visit_id,
           p.full_name AS visiting_professor,
           pv.start_date,
           pv.end_date,
           pv.status,
           COUNT(ai.seq_no) AS number_of_agenda_items
    FROM Professor_Visit pv
    INNER JOIN Person p ON pv.partner_prof_id = p.person_id
    LEFT JOIN Agenda_Item ai ON pv.visit_id = ai.visit_id
    WHERE pv.coordinator_id = @coordinator_id
    GROUP BY pv.visit_id, p.full_name, pv.start_date, pv.end_date, pv.status
);
GO

CREATE OR ALTER PROCEDURE DeclarePartnerInterest
    @partner_prof_id INT,
    @area_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Partner_Professor WHERE person_id = @partner_prof_id)
        THROW 50200, 'Partner professor does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Research_Area WHERE area_id = @area_id)
        THROW 50201, 'Research area does not exist.', 1;
    IF EXISTS (SELECT 1 FROM PP_Interest WHERE partner_prof_id = @partner_prof_id AND area_id = @area_id)
        THROW 50202, 'This research interest is already declared.', 1;
    INSERT INTO PP_Interest (partner_prof_id, area_id) VALUES (@partner_prof_id, @area_id);
    SELECT 'Research interest declared successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION FindGIUCollaborators (@partner_prof_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT ga.person_id AS academic_id,
           p.full_name AS giu_academic,
           d.name AS department,
           COUNT(DISTINCT gi.area_id) AS shared_research_areas
    FROM PP_Interest ppi
    INNER JOIN GIU_Interest gi ON ppi.area_id = gi.area_id
    INNER JOIN GIU_Academic ga ON gi.academic_id = ga.person_id
    INNER JOIN Person p ON ga.person_id = p.person_id
    INNER JOIN Department d ON ga.dept_id = d.dept_id
    WHERE ppi.partner_prof_id = @partner_prof_id
    GROUP BY ga.person_id, p.full_name, d.name
);
GO

CREATE OR ALTER PROCEDURE AcceptCoSupervision
    @opp_id INT,
    @co_supervisor_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Thesis_Topic WHERE opp_id = @opp_id)
        THROW 50203, 'Thesis topic does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Partner_Professor WHERE person_id = @co_supervisor_id)
        THROW 50204, 'Partner professor does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Thesis_Topic WHERE opp_id = @opp_id AND co_supervisor_id IS NOT NULL)
        THROW 50205, 'This topic already has a co-supervisor.', 1;
    UPDATE Thesis_Topic SET co_supervisor_id = @co_supervisor_id WHERE opp_id = @opp_id;
    SELECT 'Co-supervision accepted successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION ViewCoSupervisedTopics (@co_supervisor_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.opp_id,
           o.title AS topic,
           sup.full_name AS giu_supervisor,
           st.full_name AS accepted_student
    FROM Thesis_Topic tt
    INNER JOIN Opportunity o ON tt.opp_id = o.opp_id
    INNER JOIN Person sup ON tt.supervisor_id = sup.person_id
    LEFT JOIN Application a ON a.opp_id = o.opp_id AND a.status = 'Accepted'
    LEFT JOIN Person st ON a.student_id = st.person_id
    WHERE tt.co_supervisor_id = @co_supervisor_id
);
GO

CREATE OR ALTER PROCEDURE RequestVisit
    @partner_prof_id INT,
    @agreement_id INT,
    @host_faculty_id INT,
    @start_date DATE,
    @end_date DATE,
    @purpose VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Partner_Professor WHERE person_id = @partner_prof_id)
        THROW 50206, 'Partner professor does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Cooperation_Agreement WHERE agreement_id = @agreement_id)
        THROW 50207, 'Cooperation agreement does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Faculty WHERE faculty_id = @host_faculty_id)
        THROW 50208, 'Host faculty does not exist.', 1;
    IF @end_date < @start_date
        THROW 50209, 'End date cannot be earlier than start date.', 1;
    DECLARE @coordinator_id INT;
    SELECT @coordinator_id = coordinator_id FROM Cooperation_Agreement WHERE agreement_id = @agreement_id;
    INSERT INTO Professor_Visit
        (partner_prof_id, host_faculty_id, coordinator_id, agreement_id,
         start_date, end_date, purpose, travel_arr, accommodation_arr, status)
    VALUES
        (@partner_prof_id, @host_faculty_id, @coordinator_id, @agreement_id,
         @start_date, @end_date, @purpose, 'To be arranged', 'To be arranged', 'Requested');
    SELECT SCOPE_IDENTITY() AS NewVisitID, 'Visit requested successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION ViewVisitAgenda (@visit_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (100) PERCENT
           ai.seq_no, ai.activity_type, ai.title, ai.date_time, ai.location, ai.audience
    FROM Agenda_Item ai
    WHERE ai.visit_id = @visit_id
    ORDER BY ai.seq_no
);
GO

CREATE OR ALTER PROCEDURE JoinResearchProject
    @partner_prof_id INT,
    @project_id INT,
    @role VARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Partner_Professor WHERE person_id = @partner_prof_id)
        THROW 50210, 'Partner professor does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Research_Project WHERE project_id = @project_id)
        THROW 50211, 'Research project does not exist.', 1;
    IF EXISTS (SELECT 1 FROM PP_Participates WHERE partner_prof_id = @partner_prof_id AND project_id = @project_id)
        THROW 50212, 'This professor already participates in the project.', 1;
    INSERT INTO PP_Participates (partner_prof_id, project_id, role) VALUES (@partner_prof_id, @project_id, @role);
    SELECT 'Joined research project successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION ViewMyResearchProjects (@partner_prof_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT rp.project_id,
           rp.title AS project,
           pp.role AS my_role,
           rp.status,
           (SELECT STRING_AGG(ra.name, ', ')
            FROM Project_Area pa
            INNER JOIN Research_Area ra ON pa.area_id = ra.area_id
            WHERE pa.project_id = rp.project_id) AS research_areas,
           (SELECT COUNT(*) FROM Research_Output ro WHERE ro.project_id = rp.project_id) AS number_of_outputs
    FROM PP_Participates pp
    INNER JOIN Research_Project rp ON pp.project_id = rp.project_id
    WHERE pp.partner_prof_id = @partner_prof_id
);
GO

CREATE OR ALTER FUNCTION ViewMyUniversityPrograms (@partner_prof_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT pd.name AS department,
           pr.name AS program,
           pr.degree_level,
           (SELECT STRING_AGG(f.name, ', ')
            FROM Partner_Program_Field ppf
            INNER JOIN Field f ON ppf.field_id = f.field_id
            WHERE ppf.pprog_id = pr.pprog_id) AS fields
    FROM Partner_Professor prof
    INNER JOIN Partner_Department myd ON prof.pdept_id = myd.pdept_id
    INNER JOIN Partner_Department pd ON pd.partner_uni_id = myd.partner_uni_id
    INNER JOIN Partner_Program pr ON pr.pdept_id = pd.pdept_id
    WHERE prof.person_id = @partner_prof_id
);
GO

CREATE OR ALTER PROCEDURE UpdateCompanyProfile
    @person_id INT,
    @company_name VARCHAR(150),
    @sector VARCHAR(100),
    @position VARCHAR(100),
    @location VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Company_Rep WHERE person_id = @person_id)
        THROW 50213, 'Company representative does not exist.', 1;
    UPDATE Company_Rep
    SET company_name = ISNULL(@company_name, company_name),
        sector = ISNULL(@sector, sector),
        position = ISNULL(@position, position),
        location = ISNULL(@location, location)
    WHERE person_id = @person_id;
    SELECT 'Company profile updated successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE OfferPlacement
    @opp_id INT,
    @offered_by_rep_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50214, 'Opportunity does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Company_Rep WHERE person_id = @offered_by_rep_id)
        THROW 50215, 'Company representative does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Opportunity
               WHERE opp_id = @opp_id AND offered_by_rep_id IS NOT NULL AND offered_by_rep_id <> @offered_by_rep_id)
        THROW 50216, 'This opportunity is already offered by another company representative.', 1;
    UPDATE Opportunity SET offered_by_rep_id = @offered_by_rep_id WHERE opp_id = @opp_id;
    SELECT 'Opportunity offered as an industry placement successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION ViewMyPlacements (@offered_by_rep_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.opp_id,
           o.title AS opportunity,
           o.status,
           o.capacity,
           COUNT(a.app_id) AS applications,
           SUM(CASE WHEN a.status = 'Accepted' THEN 1 ELSE 0 END) AS accepted_students
    FROM Opportunity o
    LEFT JOIN Application a ON a.opp_id = o.opp_id
    WHERE o.offered_by_rep_id = @offered_by_rep_id
    GROUP BY o.opp_id, o.title, o.status, o.capacity
);
GO

CREATE OR ALTER FUNCTION ViewPlacementApplicants (@opp_id INT, @offered_by_rep_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT a.app_id,
           p.full_name AS applicant,
           pr.name AS program,
           s.gpa,
           (SELECT STRING_AGG(sk.name, ', ')
            FROM Student_Skill ss
            INNER JOIN Skill sk ON ss.skill_id = sk.skill_id
            WHERE ss.student_id = s.person_id) AS skills,
           a.status AS application_status
    FROM Opportunity o
    INNER JOIN Application a ON a.opp_id = o.opp_id
    INNER JOIN Student s ON a.student_id = s.person_id
    INNER JOIN Person p ON s.person_id = p.person_id
    INNER JOIN Program pr ON s.program_id = pr.program_id
    WHERE o.opp_id = @opp_id AND o.offered_by_rep_id = @offered_by_rep_id
);
GO

CREATE OR ALTER FUNCTION GetSkillMatch (@student_id INT, @opp_id INT)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @required INT, @matched INT;
    SELECT @required = COUNT(*) FROM Opp_Skill WHERE opp_id = @opp_id;
    IF @required = 0 RETURN 100.00;
    SELECT @matched = COUNT(*)
    FROM Opp_Skill os
    WHERE os.opp_id = @opp_id
      AND EXISTS (SELECT 1 FROM Student_Skill ss WHERE ss.student_id = @student_id AND ss.skill_id = os.skill_id);
    RETURN CAST(@matched * 100.0 / @required AS DECIMAL(5,2));
END;
GO

CREATE OR ALTER PROCEDURE ClosePlacement
    @opp_id INT,
    @offered_by_rep_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id AND offered_by_rep_id = @offered_by_rep_id)
        THROW 50217, 'Placement does not exist or is not offered by this representative.', 1;
    UPDATE Opportunity SET status = 'Closed' WHERE opp_id = @opp_id;
    SELECT 'Placement closed successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE SubmitThesisTopic
    @provider_id INT,
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @app_open_date DATE,
    @app_close_date DATE,
    @capacity INT,
    @location_mode VARCHAR(30),
    @agreement_id INT,
    @expected_outcomes VARCHAR(500),
    @funding_info VARCHAR(300),
    @travel_info VARCHAR(300),
    @accommodation_info VARCHAR(300),
    @supervisor_id INT,
    @co_supervisor_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Topic_Provider WHERE person_id = @provider_id)
        THROW 50218, 'This person is not a registered topic provider.', 1;
    IF NOT EXISTS (SELECT 1 FROM GIU_Academic WHERE person_id = @supervisor_id)
        THROW 50219, 'Supervisor does not exist or is not a GIU academic.', 1;
    IF @co_supervisor_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Partner_Professor WHERE person_id = @co_supervisor_id)
        THROW 50220, 'Co-supervisor does not exist or is not a partner professor.', 1;
    IF @agreement_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM Cooperation_Agreement WHERE agreement_id = @agreement_id)
        THROW 50221, 'Cooperation agreement does not exist.', 1;
    IF @app_close_date < @app_open_date
        THROW 50222, 'Application closing date cannot be earlier than opening date.', 1;
    IF @capacity <= 0
        THROW 50223, 'Capacity must be greater than zero.', 1;

    DECLARE @rep_id INT = NULL;
    IF EXISTS (SELECT 1 FROM Company_Rep WHERE person_id = @provider_id)
        SET @rep_id = @provider_id;

    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Opportunity (title, description, type, status, app_open_date, app_close_date, capacity, location_mode, agreement_id, offered_by_rep_id)
        VALUES (@title, @description, 'Thesis', 'Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id, @rep_id);
        DECLARE @opp_id INT = SCOPE_IDENTITY();
        INSERT INTO Thesis_Topic (opp_id, expected_outcomes, funding_info, travel_info, accommodation_info, provider_id, supervisor_id, co_supervisor_id)
        VALUES (@opp_id, @expected_outcomes, @funding_info, @travel_info, @accommodation_info, @provider_id, @supervisor_id, @co_supervisor_id);
        COMMIT TRANSACTION;
        SELECT @opp_id AS NewOpportunityID, 'Thesis topic submitted successfully.' AS Message;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE AddThesisArea
    @opp_id INT,
    @area_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Thesis_Topic WHERE opp_id = @opp_id)
        THROW 50224, 'Thesis topic does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Research_Area WHERE area_id = @area_id)
        THROW 50225, 'Research area does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Thesis_Area WHERE opp_id = @opp_id AND area_id = @area_id)
        THROW 50226, 'This research area is already linked to the topic.', 1;
    INSERT INTO Thesis_Area (opp_id, area_id) VALUES (@opp_id, @area_id);
    SELECT 'Research area added to thesis topic successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE UpdateThesisTopic
    @opp_id INT,
    @description VARCHAR(1000),
    @capacity INT,
    @app_close_date DATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Thesis_Topic WHERE opp_id = @opp_id)
        THROW 50227, 'Thesis topic does not exist.', 1;
    IF @capacity IS NOT NULL AND @capacity <= 0
        THROW 50228, 'Capacity must be greater than zero.', 1;
    DECLARE @open_date DATE, @accepted INT;
    SELECT @open_date = app_open_date FROM Opportunity WHERE opp_id = @opp_id;
    SELECT @accepted = COUNT(*) FROM Application WHERE opp_id = @opp_id AND status = 'Accepted';
    IF @app_close_date IS NOT NULL AND @app_close_date < @open_date
        THROW 50229, 'Closing date cannot be earlier than the opening date.', 1;
    IF @capacity IS NOT NULL AND @capacity < @accepted
        THROW 50230, 'Capacity cannot be lower than the number of accepted students.', 1;
    UPDATE Opportunity
    SET description = ISNULL(@description, description),
        capacity = ISNULL(@capacity, capacity),
        app_close_date = ISNULL(@app_close_date, app_close_date)
    WHERE opp_id = @opp_id;
    SELECT 'Thesis topic updated successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION ViewMySubmittedTopics (@provider_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.opp_id,
           o.title AS topic,
           o.status,
           sup.full_name AS supervisor,
           ISNULL(cos.full_name, 'No co-supervisor') AS co_supervisor,
           COUNT(a.app_id) AS applications,
           SUM(CASE WHEN a.status = 'Accepted' THEN 1 ELSE 0 END) AS accepted_students
    FROM Thesis_Topic tt
    INNER JOIN Opportunity o ON tt.opp_id = o.opp_id
    INNER JOIN Person sup ON tt.supervisor_id = sup.person_id
    LEFT JOIN Person cos ON tt.co_supervisor_id = cos.person_id
    LEFT JOIN Application a ON a.opp_id = o.opp_id
    WHERE tt.provider_id = @provider_id
    GROUP BY o.opp_id, o.title, o.status, sup.full_name, cos.full_name
);
GO

CREATE OR ALTER FUNCTION ViewTopicsWithoutCoSupervisor ()
RETURNS TABLE
AS
RETURN
(
    SELECT o.opp_id,
           o.title AS topic,
           prov.full_name AS provider,
           sup.full_name AS supervisor,
           (SELECT STRING_AGG(ra.name, ', ')
            FROM Thesis_Area ta
            INNER JOIN Research_Area ra ON ta.area_id = ra.area_id
            WHERE ta.opp_id = o.opp_id) AS research_areas
    FROM Thesis_Topic tt
    INNER JOIN Opportunity o ON tt.opp_id = o.opp_id
    INNER JOIN Person prov ON tt.provider_id = prov.person_id
    INNER JOIN Person sup ON tt.supervisor_id = sup.person_id
    WHERE tt.co_supervisor_id IS NULL AND o.status = 'Open'
);
GO

CREATE OR ALTER FUNCTION ViewMyProfile (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT p.person_id, p.full_name, p.email, p.phone, p.account_status,
           s.student_no, s.current_semester, s.gpa, s.language_level, s.cv,
           pr.name AS program,
           d.name AS department,
           f.name AS faculty
    FROM Person p
    INNER JOIN Student s ON p.person_id = s.person_id
    LEFT JOIN Program pr ON s.program_id = pr.program_id
    LEFT JOIN Department d ON pr.dept_id = d.dept_id
    LEFT JOIN Faculty f ON d.faculty_id = f.faculty_id
    WHERE p.person_id = @person_id
);
GO

CREATE OR ALTER FUNCTION ViewMyFields (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT DISTINCT f.field_id, f.name AS field_name, f.description
    FROM Student s
    INNER JOIN Program_Field pf ON s.program_id = pf.program_id
    INNER JOIN Field f ON pf.field_id = f.field_id
    WHERE s.person_id = @person_id
);
GO

CREATE OR ALTER PROCEDURE UpdateStudentProfile
    @person_id INT,
    @current_semester INT,
    @language_level VARCHAR(30),
    @cv VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @person_id)
        THROW 50231, 'Student does not exist.', 1;
    IF @current_semester IS NOT NULL AND @current_semester <= 0
        THROW 50232, 'Current semester must be greater than zero.', 1;
    UPDATE Student
    SET current_semester = ISNULL(@current_semester, current_semester),
        language_level = ISNULL(@language_level, language_level),
        cv = ISNULL(@cv, cv)
    WHERE person_id = @person_id;
    SELECT 'Student profile updated successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddInterest
    @person_id INT,
    @interest VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @person_id)
        THROW 50233, 'Student does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Student_Interest WHERE person_id = @person_id AND interest = @interest)
        THROW 50234, 'This interest is already recorded.', 1;
    INSERT INTO Student_Interest (person_id, interest) VALUES (@person_id, @interest);
    SELECT 'Interest added successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddCompletedCourse
    @student_id INT,
    @course_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id)
        THROW 50235, 'Student does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @course_id)
        THROW 50236, 'Course does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Completed_Course WHERE student_id = @student_id AND course_id = @course_id)
        THROW 50237, 'This course is already recorded as completed.', 1;
    INSERT INTO Completed_Course (student_id, course_id) VALUES (@student_id, @course_id);
    SELECT 'Completed course recorded successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE AddMySkill
    @student_id INT,
    @skill_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id)
        THROW 50238, 'Student does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Skill WHERE skill_id = @skill_id)
        THROW 50239, 'Skill does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Student_Skill WHERE student_id = @student_id AND skill_id = @skill_id)
        THROW 50240, 'This skill is already recorded.', 1;
    INSERT INTO Student_Skill (student_id, skill_id) VALUES (@student_id, @skill_id);
    SELECT 'Skill recorded successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION BrowseOpenOpportunities (@type VARCHAR(30))
RETURNS TABLE
AS
RETURN
(
    SELECT o.opp_id,
           o.title AS opportunity,
           o.type,
           o.location_mode,
           o.app_close_date AS closing_date,
           dbo.GetRemainingCapacity(o.opp_id) AS remaining_seats
    FROM Opportunity o
    WHERE o.status = 'Open'
      AND o.app_close_date >= CAST(GETDATE() AS DATE)
      AND (@type IS NULL OR o.type = @type)
);
GO

CREATE OR ALTER FUNCTION ViewOpportunityDetails (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.opp_id, o.title, o.description, o.type, o.status,
           o.app_open_date, o.app_close_date, o.capacity, o.location_mode,
           tt.expected_outcomes, tt.funding_info, tt.travel_info, tt.accommodation_info,
           sup.full_name AS supervisor,
           cos.full_name AS co_supervisor,
           COALESCE(sp.duration, mp.duration) AS duration,
           sp.location AS program_location,
           sp.hosting_arrangements,
           mp.mobility_type,
           msu.name AS sending_university,
           COALESCE(shu.name, mhu.name) AS host_university,
           (SELECT STRING_AGG(f.name, ', ')
            FROM Opp_Field ofl INNER JOIN Field f ON ofl.field_id = f.field_id
            WHERE ofl.opp_id = o.opp_id) AS fields,
           (SELECT STRING_AGG(pr.name, ', ')
            FROM Opp_Eligible_Program oep INNER JOIN Program pr ON oep.program_id = pr.program_id
            WHERE oep.opp_id = o.opp_id) AS eligible_programs,
           (SELECT STRING_AGG(c.code + ' - ' + c.title, ', ')
            FROM Opp_Prereq_Course opc INNER JOIN Course c ON opc.course_id = c.course_id
            WHERE opc.opp_id = o.opp_id) AS prerequisite_courses,
           (SELECT STRING_AGG(sk.name, ', ')
            FROM Opp_Skill os INNER JOIN Skill sk ON os.skill_id = sk.skill_id
            WHERE os.opp_id = o.opp_id) AS required_skills,
           (SELECT STRING_AGG(olr.language_req, ', ')
            FROM Opp_Language_Req olr
            WHERE olr.opp_id = o.opp_id) AS language_requirements
    FROM Opportunity o
    LEFT JOIN Thesis_Topic tt ON tt.opp_id = o.opp_id
    LEFT JOIN Person sup ON tt.supervisor_id = sup.person_id
    LEFT JOIN Person cos ON tt.co_supervisor_id = cos.person_id
    LEFT JOIN Short_Program sp ON sp.opp_id = o.opp_id
    LEFT JOIN University shu ON sp.host_uni_id = shu.uni_id
    LEFT JOIN Mobility_Program mp ON mp.opp_id = o.opp_id
    LEFT JOIN University mhu ON mp.host_uni_id = mhu.uni_id
    LEFT JOIN University msu ON mp.sending_uni_id = msu.uni_id
    WHERE o.opp_id = @opp_id
);
GO

CREATE OR ALTER FUNCTION ViewEligibleOpportunities (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.opp_id,
           o.title AS opportunity,
           o.type,
           o.location_mode,
           o.app_close_date AS closing_date,
           dbo.GetRemainingCapacity(o.opp_id) AS remaining_seats
    FROM Opportunity o
    WHERE o.status = 'Open'
      AND o.app_close_date >= CAST(GETDATE() AS DATE)
      AND dbo.CheckEligibility(@student_id, o.opp_id) = 1
);
GO

CREATE OR ALTER FUNCTION ViewMissingRequirements (@student_id INT, @opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT 'Course' AS requirement_type,
           c.code + ' - ' + c.title AS missing_item
    FROM Opp_Prereq_Course opc
    INNER JOIN Course c ON opc.course_id = c.course_id
    WHERE opc.opp_id = @opp_id
      AND NOT EXISTS (SELECT 1 FROM Completed_Course cc
                      WHERE cc.student_id = @student_id AND cc.course_id = opc.course_id)
    UNION ALL
    SELECT 'Skill', sk.name
    FROM Opp_Skill os
    INNER JOIN Skill sk ON os.skill_id = sk.skill_id
    WHERE os.opp_id = @opp_id
      AND NOT EXISTS (SELECT 1 FROM Student_Skill ss
                      WHERE ss.student_id = @student_id AND ss.skill_id = os.skill_id)
);
GO

CREATE OR ALTER FUNCTION RecommendThesisTopics (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT x.opp_id,
           x.title AS topic,
           x.matching_fields,
           x.matching_skills,
           x.matching_fields + x.matching_skills AS total_matches,
           RANK() OVER (ORDER BY x.matching_fields + x.matching_skills DESC) AS rank_no
    FROM (
        SELECT o.opp_id,
               o.title,
               (SELECT COUNT(DISTINCT ofl.field_id)
                FROM Opp_Field ofl
                INNER JOIN Program_Field pf ON ofl.field_id = pf.field_id
                INNER JOIN Student s ON s.program_id = pf.program_id
                WHERE ofl.opp_id = o.opp_id AND s.person_id = @student_id) AS matching_fields,
               (SELECT COUNT(DISTINCT os.skill_id)
                FROM Opp_Skill os
                INNER JOIN Student_Skill ss ON os.skill_id = ss.skill_id
                WHERE os.opp_id = o.opp_id AND ss.student_id = @student_id) AS matching_skills
        FROM Opportunity o
        INNER JOIN Thesis_Topic tt ON tt.opp_id = o.opp_id
        WHERE o.status = 'Open'
          AND o.app_close_date >= CAST(GETDATE() AS DATE)
    ) AS x
);
GO

CREATE OR ALTER PROCEDURE SubmitApplication
    @student_id INT,
    @opp_id INT,
    @info VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id)
        THROW 50241, 'Student does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id)
        THROW 50242, 'Opportunity does not exist.', 1;
    IF NOT EXISTS (SELECT 1 FROM Opportunity
                   WHERE opp_id = @opp_id AND status = 'Open' AND app_close_date >= CAST(GETDATE() AS DATE))
        THROW 50243, 'This opportunity is not open for applications.', 1;
    IF EXISTS (SELECT 1 FROM Application WHERE student_id = @student_id AND opp_id = @opp_id)
        THROW 50244, 'You have already applied to this opportunity.', 1;
    IF dbo.CheckEligibility(@student_id, @opp_id) = 0
        THROW 50245, 'You do not meet the eligibility requirements of this opportunity.', 1;
    INSERT INTO Application (app_date, status, decision_date, info, student_id, opp_id)
    VALUES (CAST(GETDATE() AS DATE), 'Pending', NULL, @info, @student_id, @opp_id);
    SELECT SCOPE_IDENTITY() AS NewApplicationID, 'Application submitted successfully.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE UploadApplicationDocument
    @app_id INT,
    @doc_type VARCHAR(50),
    @file_ref VARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Application WHERE app_id = @app_id)
        THROW 50246, 'Application does not exist.', 1;
    IF EXISTS (SELECT 1 FROM Application_Document WHERE app_id = @app_id AND doc_type = @doc_type)
    BEGIN
        UPDATE Application_Document
        SET file_ref = @file_ref, upload_date = CAST(GETDATE() AS DATE)
        WHERE app_id = @app_id AND doc_type = @doc_type;
        SELECT 'Document replaced successfully.' AS Message;
    END
    ELSE
    BEGIN
        INSERT INTO Application_Document (app_id, doc_type, file_ref, upload_date)
        VALUES (@app_id, @doc_type, @file_ref, CAST(GETDATE() AS DATE));
        SELECT 'Document uploaded successfully.' AS Message;
    END;
END;
GO

CREATE OR ALTER PROCEDURE WithdrawApplication
    @app_id INT,
    @student_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Application WHERE app_id = @app_id AND student_id = @student_id)
        THROW 50247, 'Application does not exist or does not belong to this student.', 1;
    IF NOT EXISTS (SELECT 1 FROM Application WHERE app_id = @app_id AND status = 'Pending')
        THROW 50248, 'Only pending applications can be withdrawn.', 1;
    UPDATE Application SET status = 'Withdrawn' WHERE app_id = @app_id;
    SELECT 'Application withdrawn successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION ViewMyApplications (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT a.app_id,
           o.title AS opportunity,
           o.type,
           a.app_date AS application_date,
           a.status,
           a.decision_date,
           (SELECT MIN(i.[date]) FROM Interview i
            WHERE i.app_id = a.app_id AND i.[date] >= CAST(GETDATE() AS DATE)) AS next_interview
    FROM Application a
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
);
GO

CREATE OR ALTER FUNCTION ViewMyInterviews (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT i.interview_id,
           o.title AS opportunity,
           i.[date] AS interview_date,
           i.[time] AS interview_time,
           i.location_mode AS mode,
           i.outcome,
           CASE WHEN i.[date] >= CAST(GETDATE() AS DATE) THEN 'Upcoming' ELSE 'Past' END AS timing
    FROM Interview i
    INNER JOIN Application a ON i.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
);
GO

CREATE OR ALTER FUNCTION HasAcceptedThesis (@student_id INT)
RETURNS BIT
AS
BEGIN
    DECLARE @result BIT = 0;
    IF EXISTS (SELECT 1
               FROM Application a
               INNER JOIN Thesis_Topic tt ON a.opp_id = tt.opp_id
               WHERE a.student_id = @student_id AND a.status = 'Accepted')
        SET @result = 1;
    RETURN @result;
END;
GO

CREATE OR ALTER FUNCTION ViewMyParticipations (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT pt.part_id,
           o.title AS opportunity,
           CASE WHEN m.part_id IS NOT NULL THEN 'Mobility' ELSE 'Program Participation' END AS participation_type,
           pt.start_date,
           pt.end_date,
           pt.status AS current_status
    FROM Participation pt
    INNER JOIN Application a ON pt.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    LEFT JOIN Mobility m ON m.part_id = pt.part_id
    WHERE a.student_id = @student_id
);
GO

CREATE OR ALTER FUNCTION ViewMyCourseEquivalencies (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT ce.host_course_title AS host_course,
           ce.host_credits AS credits,
           c.title AS giu_course,
           ce.transferred_credits,
           ce.approval_status
    FROM Course_Equivalency ce
    INNER JOIN Participation pt ON ce.part_id = pt.part_id
    INNER JOIN Application a ON pt.app_id = a.app_id
    LEFT JOIN Course c ON ce.giu_course_id = c.course_id
    WHERE a.student_id = @student_id
);
GO

CREATE OR ALTER FUNCTION BrowseFunding (@type VARCHAR(30))
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (100) PERCENT
           fo.fund_id, fo.name, fo.agency, fo.type, fo.amount, fo.deadline, fo.eligibility_conditions
    FROM Funding_Opportunity fo
    WHERE fo.status = 'Open'
      AND fo.deadline >= CAST(GETDATE() AS DATE)
      AND (@type IS NULL OR fo.type = @type)
    ORDER BY fo.deadline
);
GO

CREATE OR ALTER PROCEDURE NotifyApplicationStatus
    @app_id INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @student_id INT, @status VARCHAR(50), @title VARCHAR(200);
    SELECT @student_id = a.student_id, @status = a.status, @title = o.title
    FROM Application a
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.app_id = @app_id;
    IF @student_id IS NULL
        THROW 50249, 'Application does not exist.', 1;
    INSERT INTO Notification (message, [timestamp], category, urgency, read_status, recipient_id)
    VALUES ('The status of your application to "' + @title + '" is now: ' + @status + '.',
            GETDATE(),
            'Application',
            CASE WHEN @status IN ('Accepted', 'Rejected') THEN 'High' ELSE 'Normal' END,
            0,
            @student_id);
    SELECT 'Application status notification sent successfully.' AS Message;
END;
GO

CREATE OR ALTER FUNCTION ViewMyNotifications (@recipient_id INT, @unread_only BIT)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (100) PERCENT
           n.notif_id, n.message, n.[timestamp], n.category, n.urgency, n.read_status
    FROM Notification n
    WHERE n.recipient_id = @recipient_id
      AND (ISNULL(@unread_only, 0) = 0 OR n.read_status = 0)
    ORDER BY n.[timestamp] DESC
);
GO

CREATE OR ALTER FUNCTION GetUnreadCount (@recipient_id INT)
RETURNS INT
AS
BEGIN
    DECLARE @cnt INT;
    SELECT @cnt = COUNT(*) FROM Notification WHERE recipient_id = @recipient_id AND read_status = 0;
    RETURN @cnt;
END;
GO

CREATE OR ALTER PROCEDURE MarkNotificationRead
    @notif_id INT,
    @recipient_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Notification WHERE notif_id = @notif_id AND recipient_id = @recipient_id)
        THROW 50250, 'Notification does not exist or does not belong to this user.', 1;
    UPDATE Notification SET read_status = 1 WHERE notif_id = @notif_id AND recipient_id = @recipient_id;
    SELECT 'Notification marked as read.' AS Message;
END;
GO

CREATE OR ALTER PROCEDURE MarkAllNotificationsRead
    @recipient_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Person WHERE person_id = @recipient_id)
        THROW 50251, 'Person does not exist.', 1;
    UPDATE Notification SET read_status = 1 WHERE recipient_id = @recipient_id AND read_status = 0;
    DECLARE @updated INT = @@ROWCOUNT;
    SELECT @updated AS NotificationsUpdated, 'Notifications marked as read.' AS Message;
END;
GO

