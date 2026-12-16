USE master;
GO

IF DB_ID('GIU_Germany_Connect') IS NOT NULL
BEGIN
    ALTER DATABASE GIU_Germany_Connect
    SET SINGLE_USER WITH ROLLBACK IMMEDIATE;

    DROP DATABASE GIU_Germany_Connect;
END;
GO

CREATE DATABASE GIU_Germany_Connect;
GO
USE GIU_Germany_Connect;
GO
Create table Person (
person_id INT PRIMARY KEY IDENTITY(1,1),
full_name VARCHAR(150) NOT NULL,
email VARCHAR(150),
phone VARCHAR(30),
    account_status VARCHAR(20),
    profile_picture_path VARCHAR(300)
);
GO
-- One person per email (login looks people up by email).
CREATE UNIQUE INDEX UQ_Person_email ON Person (email);
GO
Create table Student (
person_id INT PRIMARY KEY,
student_no VARCHAR(20),
current_semester INT,
gpa DECIMAL(3,2),
language_level VARCHAR(30),
cv VARCHAR(300),
program_id INT,
FOREIGN KEY (person_id)
REFERENCES Person(person_id)
);
GO
Create table Student_Interest (
person_id INT,
interest VARCHAR(100),
PRIMARY KEY (person_id, interest),
FOREIGN KEY (person_id)
REFERENCES Student(person_id)
);
GO
Create table Faculty (
faculty_id INT PRIMARY KEY IDENTITY(1,1),
name VARCHAR(150) NOT NULL,
description VARCHAR(500)
);
GO
Create table Department (
dept_id INT PRIMARY KEY IDENTITY(1,1),
name VARCHAR(150) NOT NULL,
description VARCHAR(500),
faculty_id INT,
FOREIGN KEY (faculty_id)
REFERENCES Faculty(faculty_id)
);
GO
CREATE TABLE Program (
    program_id INT PRIMARY KEY IDENTITY(1,1),
    name VARCHAR(150) NOT NULL,
    degree_level VARCHAR(50),
    total_credit_hours INT,
    description VARCHAR(500),
    dept_id INT,
    FOREIGN KEY (dept_id)
    REFERENCES Department(dept_id)
);
GO
ALTER TABLE Student
ADD CONSTRAINT FK_Student_Program
FOREIGN KEY (program_id)
REFERENCES Program(program_id);
GO
CREATE TABLE Course (
    course_id INT PRIMARY KEY IDENTITY(1,1),
    code VARCHAR(20) NOT NULL,
    title VARCHAR(150) NOT NULL,
    credit_hours INT,
    level INT,
    program_id INT,
    FOREIGN KEY (program_id)
        REFERENCES Program(program_id)
);
GO
CREATE TABLE Skill (
    skill_id INT PRIMARY KEY IDENTITY(1,1),
    name VARCHAR(150) NOT NULL UNIQUE,
    category VARCHAR(50),
    description VARCHAR(500)
);
GO
CREATE TABLE Student_Skill (
    student_id INT,
    skill_id INT,
    PRIMARY KEY (student_id, skill_id),
    FOREIGN KEY (student_id)
        REFERENCES Student(person_id),
    FOREIGN KEY (skill_id)
        REFERENCES Skill(skill_id)
);
GO
CREATE TABLE Completed_Course (
    student_id INT,
    course_id INT,
    PRIMARY KEY (student_id, course_id),
    FOREIGN KEY (student_id)
        REFERENCES Student(person_id),
    FOREIGN KEY (course_id)
        REFERENCES Course(course_id)
);
GO
CREATE TABLE Field (
    field_id INT PRIMARY KEY IDENTITY(1,1),
    name VARCHAR(150) NOT NULL,
    description VARCHAR(500)
);
GO
CREATE TABLE Research_Area (
    area_id INT PRIMARY KEY IDENTITY(1,1),
    name VARCHAR(150) NOT NULL,
    description VARCHAR(500),
    field_id INT,
    FOREIGN KEY (field_id)
    REFERENCES Field(field_id)
);
GO
CREATE TABLE Prerequisite (
    course_id INT,
    prereq_course_id INT,
    PRIMARY KEY (course_id, prereq_course_id),
    FOREIGN KEY (course_id)
    REFERENCES Course(course_id),
    FOREIGN KEY (prereq_course_id)
    REFERENCES Course(course_id)
);
GO
CREATE TABLE Program_Field (
    program_id INT,
    field_id INT,
    PRIMARY KEY (program_id, field_id),
    FOREIGN KEY (program_id)
    REFERENCES Program(program_id),
    FOREIGN KEY (field_id)
    REFERENCES Field(field_id)
);
GO
CREATE TABLE GIU_Academic (
    person_id INT PRIMARY KEY,
    academic_rank VARCHAR(100),
    dept_id INT,
    FOREIGN KEY (person_id)
    REFERENCES Person(person_id),
    FOREIGN KEY (dept_id)
    REFERENCES Department(dept_id)
);
GO
CREATE TABLE GIU_Interest (
    academic_id INT,
    area_id INT,
    PRIMARY KEY (academic_id, area_id),
    FOREIGN KEY (academic_id)
    REFERENCES GIU_Academic(person_id),
    FOREIGN KEY (area_id)
    REFERENCES Research_Area(area_id)
);
GO
CREATE TABLE University (
    uni_id INT PRIMARY KEY IDENTITY(1,1),
    name VARCHAR(150) NOT NULL,
    country VARCHAR(100),
    city VARCHAR(100),
    description VARCHAR(500)
);
GO
CREATE TABLE GIU (
    uni_id INT PRIMARY KEY,
    FOREIGN KEY (uni_id)
    REFERENCES University(uni_id)
);
GO
CREATE TABLE Partner_University (
    uni_id INT PRIMARY KEY,
    partnership_status VARCHAR(100),
    contact_info VARCHAR(500),
    FOREIGN KEY (uni_id)
    REFERENCES University(uni_id)
);
GO
CREATE TABLE Partner_Department (
    pdept_id INT PRIMARY KEY IDENTITY(1,1),
    name VARCHAR(150) NOT NULL,
    description VARCHAR(500),
    partner_uni_id INT,
    FOREIGN KEY (partner_uni_id)
    REFERENCES Partner_University(uni_id)
);
GO
CREATE TABLE Partner_Professor (
    person_id INT PRIMARY KEY,
    pdept_id INT,
    title VARCHAR(100),
    FOREIGN KEY (person_id)
        REFERENCES Person(person_id),
    FOREIGN KEY (pdept_id)
        REFERENCES Partner_Department(pdept_id)
);
GO
CREATE TABLE PP_Interest (
    partner_prof_id INT,
    area_id INT,
    PRIMARY KEY (partner_prof_id, area_id),
    FOREIGN KEY (partner_prof_id)
    REFERENCES Partner_Professor(person_id),
    FOREIGN KEY (area_id)
    REFERENCES Research_Area(area_id)
);
GO
CREATE TABLE Partner_Program (
    pprog_id INT PRIMARY KEY IDENTITY(1,1),
    name VARCHAR(150) NOT NULL,
    degree_level VARCHAR(100),
    description VARCHAR(500),
    pdept_id INT,
    FOREIGN KEY (pdept_id)
    REFERENCES Partner_Department(pdept_id)
);
GO
CREATE TABLE Partner_Program_Field (
    pprog_id INT,
    field_id INT,
    PRIMARY KEY (pprog_id, field_id),
    FOREIGN KEY (pprog_id)
    REFERENCES Partner_Program(pprog_id),
    FOREIGN KEY (field_id)
    REFERENCES Field(field_id)
);
GO
CREATE TABLE Cooperation_Agreement (
    agreement_id INT PRIMARY KEY IDENTITY(1,1),
    title VARCHAR(150) NOT NULL,
    scope VARCHAR(500),
    start_date DATE,
    end_date DATE,
    status VARCHAR(100),
    partner_uni_id INT,
    coordinator_id INT,
    FOREIGN KEY (partner_uni_id)
    REFERENCES Partner_University(uni_id),
    FOREIGN KEY (coordinator_id)
    REFERENCES GIU_Academic(person_id)
);
GO
CREATE TABLE Mobility_Agreement (
    agreement_id INT PRIMARY KEY,
    exchange_terms VARCHAR(500),
    double_degree_terms VARCHAR(500),
    seat_quota INT,
    tuition_arrangement VARCHAR(500),
    FOREIGN KEY (agreement_id)
    REFERENCES Cooperation_Agreement(agreement_id)
);
GO
CREATE TABLE Mob_Agr_Program (
    agreement_id INT,
    program_id INT,
    PRIMARY KEY (agreement_id, program_id),
    FOREIGN KEY (agreement_id)
    REFERENCES Mobility_Agreement(agreement_id),
    FOREIGN KEY (program_id)
    REFERENCES Program(program_id)
);
GO
Create table Research_Agreement (
agreement_id INT PRIMARY KEY,
ip_terms VARCHAR(500),
funding_framework VARCHAR(500),
FOREIGN KEY (agreement_id)
REFERENCES Cooperation_Agreement(agreement_id)
);
GO
CREATE TABLE Mob_Agr_Semester (
    agreement_id INT,
    semester VARCHAR(30),
    PRIMARY KEY (agreement_id, semester),
    FOREIGN KEY (agreement_id)
    REFERENCES Mobility_Agreement(agreement_id)
);
GO
CREATE TABLE Res_Agr_Area (
    agreement_id INT,
    area_id INT,
    PRIMARY KEY (agreement_id, area_id),
    FOREIGN KEY (agreement_id)
    REFERENCES Research_Agreement(agreement_id),
    FOREIGN KEY (area_id)
    REFERENCES Research_Area(area_id)
);
CREATE TABLE General_MoU (
    agreement_id INT PRIMARY KEY,
    intent VARCHAR(500),
    collab_scope VARCHAR(500),
    renewal_terms VARCHAR(500),
    FOREIGN KEY (agreement_id)
    REFERENCES Cooperation_Agreement(agreement_id)
);
GO
CREATE TABLE Company_Rep (
    person_id INT PRIMARY KEY,
    company_name VARCHAR(150),
    sector VARCHAR(100),
    position VARCHAR(100),
    location VARCHAR(200),
    FOREIGN KEY (person_id)
    REFERENCES Person(person_id)
);
GO
CREATE TABLE Opportunity (
    opp_id INT PRIMARY KEY IDENTITY(1,1),
    title VARCHAR(150),
    description VARCHAR(500),
    type VARCHAR(100),
    status VARCHAR(50),
    app_open_date DATE,
    app_close_date DATE,
    capacity INT,
    location_mode VARCHAR(100),
    agreement_id INT,
    offered_by_rep_id INT,

    FOREIGN KEY (agreement_id)
    REFERENCES Cooperation_Agreement(agreement_id),

    FOREIGN KEY (offered_by_rep_id)
    REFERENCES Company_Rep(person_id)
);
GO
CREATE TABLE Opp_Language_Req (
    opp_id INT,
    language_req VARCHAR(100),
    PRIMARY KEY (opp_id, language_req),
    FOREIGN KEY (opp_id)
    REFERENCES Opportunity(opp_id)
);
GO
CREATE TABLE Opp_Relevant_Date (
    opp_id INT,
    relevant_date DATE,
    PRIMARY KEY (opp_id, relevant_date),
    FOREIGN KEY (opp_id)
    REFERENCES Opportunity(opp_id)
);
GO
CREATE TABLE Opp_Field (
    opp_id INT,
    field_id INT,
    PRIMARY KEY (opp_id, field_id),
    FOREIGN KEY (opp_id)
    REFERENCES Opportunity(opp_id),
    FOREIGN KEY (field_id)
    REFERENCES Field(field_id)
);
GO
CREATE TABLE Opp_Eligible_Program (
    opp_id INT,
    program_id INT,
    PRIMARY KEY (opp_id, program_id),
    FOREIGN KEY (opp_id)
    REFERENCES Opportunity(opp_id),
    FOREIGN KEY (program_id)
    REFERENCES Program(program_id)
);
GO
CREATE TABLE Opp_Prereq_Course (
    opp_id INT,
    course_id INT,
    PRIMARY KEY (opp_id, course_id),
    FOREIGN KEY (opp_id)
    REFERENCES Opportunity(opp_id),
    FOREIGN KEY (course_id)
    REFERENCES Course(course_id)
);
GO
CREATE TABLE Opp_Skill (
    opp_id INT,
    skill_id INT,
    PRIMARY KEY (opp_id, skill_id),
    FOREIGN KEY (opp_id)
    REFERENCES Opportunity(opp_id),
    FOREIGN KEY (skill_id)
    REFERENCES Skill(skill_id)
);
GO
CREATE TABLE Topic_Provider (
    person_id INT PRIMARY KEY,
    FOREIGN KEY (person_id)
    REFERENCES Person(person_id)
);
GO
CREATE TABLE Thesis_Topic (
    opp_id INT PRIMARY KEY,
    expected_outcomes VARCHAR(500),
    funding_info VARCHAR(500),
    travel_info VARCHAR(500),
    accommodation_info VARCHAR(500),
    provider_id INT,
    supervisor_id INT,
    co_supervisor_id INT,

    FOREIGN KEY (opp_id)
    REFERENCES Opportunity(opp_id),

    FOREIGN KEY (provider_id)
    REFERENCES Topic_Provider(person_id),

    FOREIGN KEY (supervisor_id)
    REFERENCES GIU_Academic(person_id),

    FOREIGN KEY (co_supervisor_id)
    REFERENCES Partner_Professor(person_id)
);
GO
CREATE TABLE Thesis_Area (
    opp_id INT,
    area_id INT,
    PRIMARY KEY (opp_id, area_id),
    FOREIGN KEY (opp_id)
    REFERENCES Thesis_Topic(opp_id),
    FOREIGN KEY (area_id)
    REFERENCES Research_Area(area_id)
);
GO
CREATE TABLE Short_Program (
    opp_id INT PRIMARY KEY,
    duration VARCHAR(100),
    location VARCHAR(200),
    hosting_arrangements VARCHAR(500),
    host_uni_id INT,

    FOREIGN KEY (opp_id)
    REFERENCES Opportunity(opp_id),

    FOREIGN KEY (host_uni_id)
    REFERENCES University(uni_id)
);
GO
CREATE TABLE Mobility_Program (
    opp_id INT PRIMARY KEY,
    mobility_type VARCHAR(100),
    duration VARCHAR(100),
    sending_uni_id INT,
    host_uni_id INT,

    FOREIGN KEY (opp_id)
    REFERENCES Opportunity(opp_id),

    FOREIGN KEY (sending_uni_id)
    REFERENCES University(uni_id),

    FOREIGN KEY (host_uni_id)
    REFERENCES University(uni_id)
);
GO
CREATE TABLE Interviewer (
    interviewer_id INT PRIMARY KEY IDENTITY(1,1),
    role VARCHAR(100),
    person_id INT,
    FOREIGN KEY (person_id)
    REFERENCES Person(person_id)
);
GO
CREATE TABLE Notification (
    notif_id INT PRIMARY KEY IDENTITY(1,1),
    message VARCHAR(500),
 [timestamp] DATETIME,
    category VARCHAR(100),
    urgency VARCHAR(50),
    read_status BIT,
    recipient_id INT,
    FOREIGN KEY (recipient_id)
    REFERENCES Person(person_id)
);
GO
CREATE TABLE Application (
    app_id INT PRIMARY KEY IDENTITY(1,1),
    app_date DATE,
    status VARCHAR(50),
    decision_date DATE,
    info VARCHAR(500),
    student_id INT,
    opp_id INT,

    FOREIGN KEY (student_id)
    REFERENCES Student(person_id),

    FOREIGN KEY (opp_id)
    REFERENCES Opportunity(opp_id)
);
GO
CREATE TABLE Application_Document (
    app_id INT,
    doc_type VARCHAR(100),
    file_ref VARCHAR(300),
    upload_date DATE,
    PRIMARY KEY (app_id, doc_type),
    FOREIGN KEY (app_id)
    REFERENCES Application(app_id)
);
GO
CREATE TABLE Interview (
    interview_id INT PRIMARY KEY IDENTITY(1,1),
    date DATE,
    time TIME,
    location_mode VARCHAR(100),
    outcome VARCHAR(100),
    notes VARCHAR(500),
    app_id INT,
    FOREIGN KEY (app_id)
    REFERENCES Application(app_id)
);
GO
CREATE TABLE Conducts_Interview (
    interviewer_id INT,
    interview_id INT,
    PRIMARY KEY (interviewer_id, interview_id),
    FOREIGN KEY (interviewer_id)
    REFERENCES Interviewer(interviewer_id),
    FOREIGN KEY (interview_id)
    REFERENCES Interview(interview_id)
);
GO
CREATE TABLE Participation (
    part_id INT PRIMARY KEY IDENTITY(1,1) ,
    status VARCHAR(100),
    start_date DATE,
    end_date DATE,
    app_id INT,
    FOREIGN KEY (app_id)
    REFERENCES Application(app_id)
);
GO
CREATE TABLE Mobility (
    part_id INT PRIMARY KEY,
    pre_travel_status VARCHAR(100),
    during_status VARCHAR(100),
    post_status VARCHAR(100),
    final_outcome VARCHAR(100),
    host_uni_id INT,

    FOREIGN KEY (part_id)
        REFERENCES Participation(part_id),

    FOREIGN KEY (host_uni_id)
        REFERENCES University(uni_id)
);
GO
CREATE TABLE Course_Equivalency (
    part_id INT NOT NULL,
    host_course_title VARCHAR(150) NOT NULL,
    host_credits DECIMAL(4,1),
    transferred_credits DECIMAL(4,1),
    approval_status VARCHAR(100),
    giu_course_id INT,
    PRIMARY KEY (part_id, host_course_title),
    FOREIGN KEY (part_id) REFERENCES Mobility(part_id),
    FOREIGN KEY (giu_course_id) REFERENCES Course(course_id)
);
GO
CREATE TABLE Program_Participation (
    part_id INT PRIMARY KEY,
    payment_status VARCHAR(100),
    visa_status VARCHAR(100),
    travel_status VARCHAR(100),
    FOREIGN KEY (part_id)
    REFERENCES Participation(part_id)
);
GO
CREATE TABLE Professor_Visit (
    visit_id INT PRIMARY KEY IDENTITY(1,1),
    start_date DATE,
    end_date DATE,
    purpose VARCHAR(500),
    travel_arr VARCHAR(500),
    accommodation_arr VARCHAR(500),
    status VARCHAR(100),
    follow_up_report VARCHAR(500),
    partner_prof_id INT,
    host_faculty_id INT,
    coordinator_id INT,
    agreement_id INT,

    FOREIGN KEY (partner_prof_id)
    REFERENCES Partner_Professor(person_id),

    FOREIGN KEY (host_faculty_id)
    REFERENCES Faculty(faculty_id),

    FOREIGN KEY (coordinator_id)
    REFERENCES GIU_Academic(person_id),

    FOREIGN KEY (agreement_id)
    REFERENCES Cooperation_Agreement(agreement_id)
);
GO
CREATE TABLE Visit_Outcome (
    visit_id INT,
    outcome VARCHAR(500),
    PRIMARY KEY (visit_id, outcome),
    FOREIGN KEY (visit_id)
    REFERENCES Professor_Visit(visit_id)
);
GO
CREATE TABLE Agenda_Item (
    visit_id INT,
    seq_no INT,
    activity_type VARCHAR(100),
    title VARCHAR(150),
    date_time DATETIME,
    location VARCHAR(200),
    audience VARCHAR(200),

    PRIMARY KEY (visit_id, seq_no),

    FOREIGN KEY (visit_id)
    REFERENCES Professor_Visit(visit_id)
);
GO
CREATE TABLE Research_Project (
    project_id INT PRIMARY KEY IDENTITY(1,1),
    title VARCHAR(150),
    description VARCHAR(500),
    status VARCHAR(100),
    start_date DATE,
    end_date DATE,
    res_agreement_id INT,

    FOREIGN KEY (res_agreement_id)
    REFERENCES Research_Agreement(agreement_id)
);
GO
CREATE TABLE Project_Deadline (
    project_id INT,
    deadline DATE,
    PRIMARY KEY (project_id, deadline),
    FOREIGN KEY (project_id)
    REFERENCES Research_Project(project_id)
);
GO
CREATE TABLE Project_Area (
    project_id INT,
    area_id INT,
    PRIMARY KEY (project_id, area_id),
    FOREIGN KEY (project_id)
    REFERENCES Research_Project(project_id),
    FOREIGN KEY (area_id)
    REFERENCES Research_Area(area_id)
);
GO
CREATE TABLE GIU_Participates (
    academic_id INT,
    project_id INT,
    role VARCHAR(100),
    PRIMARY KEY (academic_id, project_id),
    FOREIGN KEY (academic_id)
    REFERENCES GIU_Academic(person_id),
    FOREIGN KEY (project_id)
    REFERENCES Research_Project(project_id)
);
GO
CREATE TABLE PP_Participates (
    partner_prof_id INT,
    project_id INT,
    role VARCHAR(100),
    PRIMARY KEY (partner_prof_id, project_id),
    FOREIGN KEY (partner_prof_id)
    REFERENCES Partner_Professor(person_id),
    FOREIGN KEY (project_id)
    REFERENCES Research_Project(project_id)
);
GO
CREATE TABLE Research_Output (
    output_id INT PRIMARY KEY IDENTITY(1,1),
    type VARCHAR(100),
    title VARCHAR(150),
    date DATE,
    reference VARCHAR(300),
    status VARCHAR(100),
    project_id INT,

    FOREIGN KEY (project_id)
    REFERENCES Research_Project(project_id)
);
GO
CREATE TABLE Funding_Opportunity (
    fund_id INT PRIMARY KEY IDENTITY(1,1),
    name VARCHAR(150),
    agency VARCHAR(150),
    type VARCHAR(100),
    amount DECIMAL(12,2),
    deadline DATE,
    eligibility_conditions VARCHAR(500),
    status VARCHAR(100)
);
GO
CREATE TABLE Project_Targets_Fund (
    project_id INT,
    fund_id INT,
    PRIMARY KEY (project_id, fund_id),
    FOREIGN KEY (project_id)
    REFERENCES Research_Project(project_id),
    FOREIGN KEY (fund_id)
    REFERENCES Funding_Opportunity(fund_id)
);
GO
CREATE TABLE Fund_Supports_Mobility (
    fund_id INT,
    part_id INT,
    PRIMARY KEY (fund_id, part_id),
    FOREIGN KEY (fund_id)
    REFERENCES Funding_Opportunity(fund_id),
    FOREIGN KEY (part_id)
REFERENCES Mobility(part_id)
);
GO

CREATE TABLE User_Account (
    account_id INT PRIMARY KEY IDENTITY(1,1),
    person_id INT NOT NULL UNIQUE,
    password_hash VARCHAR(500) NOT NULL,
    role_name VARCHAR(50) NOT NULL,
    is_active BIT NOT NULL DEFAULT 1,
    created_at DATETIME NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (person_id)
    REFERENCES Person(person_id)
);
GO
