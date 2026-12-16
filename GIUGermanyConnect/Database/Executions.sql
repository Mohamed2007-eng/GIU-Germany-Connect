USE GIU_Germany_Connect;
GO
PRINT '--- 1. SYSTEM ADMIN ---';

SELECT * FROM dbo.ViewPersonInfo(1);
SELECT * FROM dbo.ViewPersonInfo(9);
SELECT * FROM dbo.ViewPersonInfo(13);
SELECT * FROM dbo.ViewPersonInfo(16);

EXEC AddStudent 'Salma Nabil','salma.nabil@student.giu.example','+201001000010','2025-0010',2,3.40,'B1','/cv/salma_nabil.pdf',1;
EXEC AddGIUAcademic 'Dr. Nabil Farouk','nabil.farouk@giu.example','+201002000005','Lecturer',1;
EXEC AddPartnerProfessor 'Prof. Elena Roth','elena.roth@kit-partner.example','+497210000004','Professor',5;
EXEC AddCompanyRep 'Thomas Keller','thomas.keller@demosoft.example','+491530000003','DemoSoft AG','Software','Recruiter','Berlin, Germany';

EXEC UpdatePersonContact 1,'ahmed.hassan.new@student.giu.example','+201001000011';
EXEC UpdateAccountStatus 8,'Active';
EXEC RegisterTopicProvider 11;
EXEC RegisterInterviewer 11,'Panel Member';

EXEC AddFaculty 'Faculty of Design','Art and design';
DECLARE @fac INT = (SELECT MAX(faculty_id) FROM Faculty);
EXEC AddDepartment 'Interior Design','Spaces and interiors',@fac;
DECLARE @dep INT = (SELECT MAX(dept_id) FROM Department);
EXEC AddProgram 'BSc Interior Design','Bachelor',140,'Design degree',@dep;
DECLARE @prog INT = (SELECT MAX(program_id) FROM Program);
EXEC ClassifyProgram @prog,3;
EXEC AddCourse 'DS101','Design Basics',5,1,@prog;
EXEC AddCourse 'DS201','Advanced Design',5,2,@prog;
DECLARE @c2 INT = (SELECT MAX(course_id) FROM Course);
DECLARE @c1 INT = @c2 - 1;
EXEC AddPrerequisite @c2,@c1;
EXEC AddField 'Design','Visual and spatial design';
DECLARE @fld INT = (SELECT MAX(field_id) FROM Field);
EXEC AddResearchArea 'Human-Computer Interaction','User experience research',@fld;
EXEC AddSkill 'Figma','Technical','UI design tool';

EXEC AddPartnerUniversity 'RWTH Aachen University','Germany','Aachen','Technical university','Active','info@rwth-partner.example';
DECLARE @pu INT = (SELECT MAX(uni_id) FROM Partner_University);
EXEC AddPartnerDepartment 'Computer Science','CS department',@pu;
DECLARE @pd INT = (SELECT MAX(pdept_id) FROM Partner_Department);
EXEC AddPartnerProgram 'MSc Computer Science','Master','Advanced computer science',@pd,1;

SELECT * FROM dbo.GetUserStatsByRole();
EXEC SendNotification 1,'Welcome to the GIU Germany Connect portal.','General','Normal';


BEGIN TRY EXEC UpdateAccountStatus 8,'Banned'; END TRY
BEGIN CATCH SELECT 'EXPECTED ERROR: ' + ERROR_MESSAGE() AS result; END CATCH;

BEGIN TRY EXEC RegisterTopicProvider 1; END TRY
BEGIN CATCH SELECT 'EXPECTED ERROR: ' + ERROR_MESSAGE() AS result; END CATCH;
GO

PRINT '--- 2. COOPERATION COORDINATOR ---';

DECLARE @newpu INT = (SELECT MAX(uni_id) FROM Partner_University);

EXEC CreateMobilityAgreement 'GIU-RWTH Exchange Agreement','Exchange for engineering students','2026-12-01','2029-11-30',@newpu,9,'One semester exchange',NULL,6,'Tuition waived at host university';
DECLARE @mag INT = (SELECT MAX(agreement_id) FROM Cooperation_Agreement);
EXEC CreateResearchAgreement 'GIU-RWTH Research Agreement','Joint robotics research','2026-12-01','2029-11-30',@newpu,10,'Shared IP','Joint funding framework';
DECLARE @rag INT = (SELECT MAX(agreement_id) FROM Cooperation_Agreement);
EXEC CreateGeneralMoU 'GIU-RWTH General MoU','General cooperation','2026-12-01','2029-11-30',@newpu,9,'Strengthen ties','Visits and events','Renewable for 3 years';

EXEC AddAgreementProgram @mag,1;
EXEC AddAgreementSemester @mag,'5';
EXEC AddAgreementResearchArea @rag,5;
EXEC UpdateAgreementStatus @mag,'Active';

SELECT * FROM dbo.GetExpiringAgreements(60);
SELECT * FROM dbo.ViewPartnerHistory(3);
SELECT dbo.GetAgreementSeatUsage(1) AS seat_usage_percent;

EXEC ScheduleProfessorVisit 13,1,9,1,'2027-02-01','2027-02-05','Guest lecture series','Flight booked by GIU','GIU guest house';
DECLARE @visit INT = (SELECT MAX(visit_id) FROM Professor_Visit);
EXEC AddAgendaItem @visit,'Lecture','Opening lecture','2027-02-01T10:00:00','Hall A','Students';
EXEC AddAgendaItem @visit,'Workshop','Research workshop','2027-02-02T10:00:00','Lab 3','Researchers';
EXEC NotifyVisitAgenda @visit;
EXEC UpdateVisitStatus @visit,'In Progress';
EXEC AddVisitOutcome @visit,'Agreed on a joint workshop';
EXEC CompleteProfessorVisit @visit,'Visit completed. Joint workshop planned for next semester.';

SELECT * FROM dbo.ViewVisitsInPeriod('2026-01-01','2027-12-31');
SELECT * FROM dbo.GetFacultyDashboard(1);
SELECT * FROM dbo.GetPartnerDashboard();
SELECT * FROM dbo.GetTopPartners(3) ORDER BY accepted_students DESC, university_name;
SELECT * FROM dbo.RankPartnersByActivity() ORDER BY activity_rank;
SELECT * FROM dbo.GetMobilityTrend() ORDER BY [year];
GO

PRINT '--- 3. PROGRAM COORDINATOR ---';

EXEC CreateShortProgram 'AI Winter School at KIT','Two-week winter school','2026-11-20','2027-01-20',15,'On-site',4,'2 weeks','Karlsruhe, Germany','Dorm accommodation',5;
DECLARE @sp INT = (SELECT MAX(opp_id) FROM Opportunity);
EXEC CreateMobilityProgram 'Exchange Semester at KIT - Fall 2027','One semester exchange at KIT','2026-11-20','2027-03-01',4,'On-site',4,'Exchange','1 semester',1,5;

EXEC AddOpportunityField @sp,2;
EXEC AddEligibleProgram @sp,2;
EXEC AddOpportunityPrerequisite @sp,1;
EXEC AddRequiredSkill @sp,1;
EXEC AddLanguageRequirement @sp,'English B2';
EXEC AddRelevantDate @sp,'2027-02-01';
EXEC UpdateOpportunityStatus @sp,'Open';

SELECT * FROM dbo.ViewOpportunityApplications(1);

DECLARE @iv_date DATE = DATEADD(YEAR, 1, CAST(GETDATE() AS DATE));
EXEC ScheduleInterview 4,@iv_date,'11:00','Online';
DECLARE @iv INT = (SELECT MAX(interview_id) FROM Interview);
EXEC AssignInterviewer @iv,1;

SELECT dbo.GetRemainingCapacity(7) AS seats_left_opp7;
EXEC DecideApplication 6,'Accepted';
EXEC DecideApplication 15,'Rejected';
EXEC DecideApplication 8,'Accepted';

EXEC CreateParticipation 6,'2027-02-15','2027-07-15';
EXEC CreateParticipation 8,'2027-02-10','2027-03-03';

EXEC UpdateMobilityStatus 3,'Completed','In Progress','Not Started',NULL;
EXEC UpdateProgramParticipation 4,'Paid','Approved','Booked';

EXEC RecordCourseEquivalency 3,'Software Engineering II',6.0,6.0,3;
EXEC DecideCourseEquivalency 3,'Software Engineering II','Approved';
EXEC DecideCourseEquivalency 2,'German for Engineers','Approved';
SELECT dbo.GetTransferredCredits(1) AS credits_part1;
SELECT dbo.GetTransferredCredits(2) AS credits_part2;
EXEC LinkFundingToMobility 3,1;

SELECT * FROM dbo.GetOpportunityFillRates();
SELECT * FROM dbo.GetApplicationStatsByType();
EXEC NotifyUpcomingDeadlines 30;


BEGIN TRY EXEC DecideApplication 6,'Accepted'; END TRY
BEGIN CATCH SELECT 'EXPECTED ERROR: ' + ERROR_MESSAGE() AS result; END CATCH;

BEGIN TRY EXEC CreateParticipation 1,'2027-03-01','2027-06-01'; END TRY
BEGIN CATCH SELECT 'EXPECTED ERROR: ' + ERROR_MESSAGE() AS result; END CATCH;


BEGIN TRY EXEC SubmitApplication 4,1,'Missing requirements'; END TRY
BEGIN CATCH SELECT 'EXPECTED ERROR: ' + ERROR_MESSAGE() AS result; END CATCH;

BEGIN TRY EXEC SubmitApplication 2,1,'Duplicate'; END TRY
BEGIN CATCH SELECT 'EXPECTED ERROR: ' + ERROR_MESSAGE() AS result; END CATCH;

BEGIN TRY EXEC SubmitApplication 4,4,'Closed opportunity'; END TRY
BEGIN CATCH SELECT 'EXPECTED ERROR: ' + ERROR_MESSAGE() AS result; END CATCH;

EXEC CreateShortProgram 'Mini Workshop','One-day workshop','2026-11-14','2027-01-31',1,'On-site',NULL,'1 day','Cairo, Egypt','On campus',1;
DECLARE @mini INT = (SELECT MAX(opp_id) FROM Opportunity);
EXEC AddEligibleProgram @mini,1;
EXEC SubmitApplication 3,@mini,'First applicant';
DECLARE @a1 INT = (SELECT MAX(app_id) FROM Application);
EXEC SubmitApplication 4,@mini,'Second applicant';
DECLARE @a2 INT = (SELECT MAX(app_id) FROM Application);
EXEC DecideApplication @a1,'Accepted';
BEGIN TRY EXEC DecideApplication @a2,'Accepted'; END TRY
BEGIN CATCH SELECT 'EXPECTED ERROR: ' + ERROR_MESSAGE() AS result; END CATCH;
GO

PRINT '--- 4. GIU ACADEMIC ---';

EXEC DeclareResearchInterest 9,5;
EXEC RemoveResearchInterest 9,5;
SELECT * FROM dbo.ViewSupervisedTopics(9);
SELECT * FROM dbo.FindPartnerCollaborators(10);
SELECT * FROM dbo.FindCoSupervisors(1) ORDER BY rank_no;
SELECT * FROM dbo.ViewTopicApplicants(1);
SELECT dbo.CheckEligibility(1,2) AS eligible_student1_opp2;
SELECT dbo.CheckEligibility(4,1) AS eligible_student4_opp1;
EXEC EvaluateInterview 2,'Passed','Strong candidate';

EXEC CreateResearchProject 'Green AI','Energy-efficient machine learning','2027-01-01','2027-12-31',2,9;
DECLARE @proj INT = (SELECT MAX(project_id) FROM Research_Project);
EXEC AddProjectArea @proj,1;
EXEC AddGIUParticipant 10,@proj,'Co-Investigator';
EXEC AddProjectDeadline @proj,'2027-03-01';
EXEC RecordResearchOutput @proj,'Report','Project plan','2027-01-15','GIU-RPT-2027-01','Submitted';
EXEC LinkProjectToFunding @proj,1;

SELECT * FROM dbo.ViewProjectOutputs(1) ORDER BY [date];
SELECT * FROM dbo.GetMyProjectDeadlines(10,60);
SELECT * FROM dbo.ViewMyCoordinatedVisits(9);
GO

PRINT '--- 5. PARTNER PROFESSOR ---';

EXEC DeclarePartnerInterest 13,2;
SELECT * FROM dbo.FindGIUCollaborators(14);
EXEC AcceptCoSupervision 2,14;
SELECT * FROM dbo.ViewCoSupervisedTopics(14);
EXEC RequestVisit 14,2,1,'2027-03-10','2027-03-14','Project review meeting';
SELECT * FROM dbo.ViewVisitAgenda(1) ORDER BY seq_no;
EXEC JoinResearchProject 15,1,'Collaborator';
SELECT * FROM dbo.ViewMyResearchProjects(14);
SELECT * FROM dbo.ViewMyUniversityPrograms(13);
GO

PRINT '--- 6. COMPANY REPRESENTATIVE ---';

EXEC UpdateCompanyProfile 17,'TechNova Solutions','Information Technology','Head of Talent','Cairo, Egypt';
EXEC OfferPlacement 6,17;
SELECT * FROM dbo.ViewMyPlacements(17);
SELECT * FROM dbo.ViewPlacementApplicants(10,17);
SELECT dbo.GetSkillMatch(4,10) AS skill_match_percent;
EXEC ClosePlacement 6,17;
GO

PRINT '--- 7. TOPIC PROVIDER ---';

EXEC SubmitThesisTopic
    @provider_id = 11,
    @title = 'Edge AI for Robotics',
    @description = 'Thesis on running ML models on embedded robot hardware',
    @app_open_date = '2026-11-15',
    @app_close_date = '2027-02-15',
    @capacity = 2,
    @location_mode = 'Hybrid',
    @agreement_id = NULL,
    @expected_outcomes = 'Prototype and evaluation report',
    @funding_info = NULL,
    @travel_info = NULL,
    @accommodation_info = NULL,
    @supervisor_id = 11,
    @co_supervisor_id = 13;
DECLARE @thesis INT = (SELECT MAX(opp_id) FROM Opportunity);
EXEC AddThesisArea @thesis,5;
EXEC UpdateThesisTopic @thesis,'Updated: thesis on ML models for embedded robot hardware',3,'2027-02-28';
SELECT * FROM dbo.ViewMySubmittedTopics(11);
SELECT * FROM dbo.ViewTopicsWithoutCoSupervisor();
GO
PRINT '--- 8. STUDENT ---';

SELECT * FROM dbo.ViewMyProfile(1);
SELECT * FROM dbo.ViewMyFields(1);
EXEC UpdateStudentProfile 1,8,'C1','/cv/ahmed_hassan_v2.pdf';
EXEC AddInterest 1,'Robotics';
EXEC AddCompletedCourse 6,1;
EXEC AddMySkill 6,1;

SELECT * FROM dbo.BrowseOpenOpportunities('Thesis');
SELECT * FROM dbo.ViewOpportunityDetails(1);
SELECT * FROM dbo.ViewEligibleOpportunities(1);
SELECT * FROM dbo.ViewMissingRequirements(4,1);
SELECT * FROM dbo.RecommendThesisTopics(1) ORDER BY rank_no;

EXEC SubmitApplication 1,2,'Interested in secure databases';
DECLARE @app INT = (SELECT MAX(app_id) FROM Application);
EXEC UploadApplicationDocument @app,'CV','/docs/new/cv.pdf';

BEGIN TRY EXEC DecideApplication @app,'Accepted'; END TRY
BEGIN CATCH SELECT 'EXPECTED ERROR: ' + ERROR_MESSAGE() AS result; END CATCH;

EXEC WithdrawApplication @app,1;
EXEC SubmitApplication 7,11,'Interested in cloud robotics';

SELECT * FROM dbo.ViewMyApplications(1);
SELECT * FROM dbo.ViewMyInterviews(1);
SELECT dbo.HasAcceptedThesis(1) AS student1_has_thesis;
SELECT dbo.HasAcceptedThesis(2) AS student2_has_thesis;
SELECT * FROM dbo.ViewMyParticipations(7);
SELECT * FROM dbo.ViewMyCourseEquivalencies(7);
SELECT * FROM dbo.BrowseFunding('Mobility') ORDER BY deadline;
EXEC NotifyApplicationStatus 1;
GO
PRINT '--- 9. NOTIFICATIONS ---';

SELECT * FROM dbo.ViewMyNotifications(1,0) ORDER BY [timestamp] DESC;
SELECT * FROM dbo.ViewMyNotifications(9,1) ORDER BY [timestamp] DESC;
SELECT dbo.GetUnreadCount(1) AS unread_before;
EXEC MarkNotificationRead 1,1;
SELECT dbo.GetUnreadCount(1) AS unread_after;
SELECT dbo.GetUnreadCount(9) AS unread_user9_before;
EXEC MarkAllNotificationsRead 9;
SELECT dbo.GetUnreadCount(9) AS unread_user9_after;
GO