use GIU_Germany_Connect;
GO
INSERT INTO Faculty (name, description) VALUES
('Faculty of Informatics and Computer Science', 'Computing, software, data and AI'),
('Faculty of Engineering', 'Mechatronics, electrical and mechanical engineering'),
('Faculty of Management', 'Business administration and business informatics');

INSERT INTO Department (name, description, faculty_id) VALUES
('Computer Science', 'Core computer science and software engineering', 1),
('Data Science and AI', 'Machine learning, data engineering and AI', 1),
('Mechatronics', 'Control, robotics and embedded systems', 2),
('Business Administration', 'Management, operations and business informatics', 3);

INSERT INTO Program (name, degree_level, total_credit_hours, description, dept_id) VALUES
('BSc Computer Science', 'Bachelor', 144, 'Foundations of computing and software development', 1),
('BSc Artificial Intelligence', 'Bachelor', 144, 'Machine learning, NLP and intelligent systems', 2),
('BSc Mechatronics Engineering', 'Bachelor', 160, 'Mechanical, electrical and software integration', 3),
('BSc Business Informatics', 'Bachelor', 140, 'IT-enabled business processes', 4),
('MSc Data Science', 'Master', 90, 'Advanced analytics and large-scale data processing', 2);
GO
INSERT INTO Course (code, title, credit_hours, level, program_id) VALUES
('CS101','Introduction to Programming',6,1,1),
('CS201','Data Structures and Algorithms',6,2,1),
('CS301','Database Systems',6,3,1),
('CS350','Machine Learning',6,3,2),
('AI201','Linear Algebra for AI',5,2,2),
('AI301','Deep Learning',6,3,2),
('ME101','Statics',5,1,3),
('ME201','Control Systems',6,2,3),
('BI101','Business Fundamentals',5,1,4),
('BI301','ERP Systems',6,3,4);
INSERT INTO University (name, country, city, description) VALUES
('German International University of Applied Sciences','Egypt','Cairo','GIU, the home university'), 
('Technical University of Munich','Germany','Munich','Leading German technical university'),        
('University of Stuttgart','Germany','Stuttgart','Research university, engineering and computing'),
('Technical University of Berlin','Germany','Berlin','Technical university in the capital'),       
('Karlsruhe Institute of Technology','Germany','Karlsruhe','Research university and national lab');

INSERT INTO GIU (uni_id) VALUES (1);

INSERT INTO Partner_University (uni_id, partnership_status, contact_info) VALUES
(2,'Active','international@tum-partner.example'),
(3,'Active','incoming@stuttgart-partner.example'),
(4,'Active','cooperation@tub-partner.example'),
(5,'Active','mobility@kit-partner.example');

INSERT INTO Partner_Department (name, description, partner_uni_id) VALUES
('Informatics','Computer science and informatics',2),            
('Electrical Engineering','Electrical and information technology',2),
('Computer Science','Computer science and AI',3),                
('Mechanical Engineering','Mechanical and robotics engineering',4),   
('Informatics','Informatics and applied AI',5);                  

INSERT INTO Partner_Program (name, degree_level, description, pdept_id) VALUES
('MSc Informatics','Master','Advanced informatics',1),
('MSc Robotics and Automation','Master','Robotics and control',2),
('BSc Computer Science','Bachelor','Computer science fundamentals',3),
('MSc Mechanical Engineering','Master','Advanced mechanical engineering',4),
('MSc Artificial Intelligence','Master','Machine learning and AI',5);
GO
INSERT INTO Prerequisite (course_id, prereq_course_id) VALUES
(2,1),(3,2),(4,2),(6,5),(6,4),(8,7),(10,9);

INSERT INTO Field (name, description) VALUES
('Computer Science','Computing theory and systems'),
('Artificial Intelligence','Learning and reasoning systems'),
('Engineering','Applied engineering disciplines'),
('Business and Management','Organisation, strategy and operations'),
('Data Science','Data analysis and engineering');
GO
INSERT INTO Partner_Program_Field (pprog_id, field_id) VALUES
(1,1),(1,2),(2,3),(3,1),(4,3),(5,2),(5,5);
GO
INSERT INTO Research_Area (name, description, field_id) VALUES
('Machine Learning','Statistical and deep learning methods',2),      
('Natural Language Processing','Language understanding and generation',2),
('Database Systems','Storage, querying and transactions',1),         
('Cybersecurity','Secure systems and privacy',1),                    
('Robotics','Autonomous and industrial robots',3),                   
('Renewable Energy Systems','Solar, wind and storage technologies',3),
('Business Analytics','Data-driven decision making',4),              
('Big Data','Large-scale data processing',5);                        

INSERT INTO Skill (name, category, description) VALUES
('Python','Technical','Python programming'),                 
('SQL','Technical','Relational querying'),                   
('Java','Technical','Java programming'),                     
('Machine Learning','Technical','Training and evaluating models'), 
('Data Analysis','Analytical','Exploring and interpreting data'),  
('Project Management','Soft','Planning and delivery'),       
('Communication','Soft','Written and oral communication'),   
('Embedded C','Technical','C for microcontrollers');         
USE GIU_Germany_Connect;
GO
INSERT INTO Program_Field (program_id, field_id) VALUES
(1,1),(2,2),(2,5),(3,3),(4,4),(4,1),(5,5),(5,2);
GO
USE GIU_Germany_Connect;
GO
INSERT INTO Person (full_name, email, phone, account_status) VALUES
('Ahmed Hassan','ahmed.hassan@student.giu.example','+201001000001','Active'),   
('Sara Mohamed','sara.mohamed@student.giu.example','+201001000002','Active'),   
('Omar Khaled','omar.khaled@student.giu.example','+201001000003','Active'),     
('Nour El-Din','nour.eldin@student.giu.example','+201001000004','Active'),      
('Mariam Adel','mariam.adel@student.giu.example','+201001000005','Active'),     
('Youssef Samir','youssef.samir@student.giu.example','+201001000006','Active'), 
('Hana Tarek','hana.tarek@student.giu.example','+201001000007','Active'),       
('Karim Mostafa','karim.mostafa@student.giu.example','+201001000008','Inactive'),
('Dr. Mona Fathy','mona.fathy@giu.example','+201002000001','Active'),           
('Dr. Tamer Ezzat','tamer.ezzat@giu.example','+201002000002','Active'),         
('Dr. Laila Hamdy','laila.hamdy@giu.example','+201002000003','Active'),         
('Dr. Hossam Radwan','hossam.radwan@giu.example','+201002000004','Suspended'),  
('Prof. Klaus Weber','klaus.weber@tum-partner.example','+498900000001','Active'),          
('Prof. Anna Schmidt','anna.schmidt@stuttgart-partner.example','+497110000002','Active'),  
('Prof. Markus Vogel','markus.vogel@tub-partner.example','+493000000003','Active'),        
('Julia Becker','julia.becker@autodrive.example','+491510000001','Active'),     
('Daniel Fischer','daniel.fischer@technova.example','+491520000002','Active');  

INSERT INTO Student (person_id, student_no, current_semester, gpa, language_level, cv, program_id) VALUES
(1,'2024-0001',7,3.60,'B2','/cv/ahmed_hassan.pdf',1),
(2,'2024-0002',6,3.85,'C1','/cv/sara_mohamed.pdf',2),
(3,'2024-0003',7,3.10,'B1','/cv/omar_khaled.pdf',1),
(4,'2024-0004',6,3.45,'B2','/cv/nour_eldin.pdf',1),
(5,'2024-0005',5,3.70,'B2','/cv/mariam_adel.pdf',2),
(6,'2024-0006',6,2.95,'A2','/cv/youssef_samir.pdf',3),
(7,'2023-0007',8,3.30,'B2','/cv/hana_tarek.pdf',1),
(8,'2023-0008',8,2.80,'B1','/cv/karim_mostafa.pdf',1);

INSERT INTO GIU_Academic (person_id, academic_rank, dept_id) VALUES
(9,'Associate Professor',1),(10,'Professor',2),(11,'Assistant Professor',3),(12,'Lecturer',4);

INSERT INTO Partner_Professor (person_id, pdept_id, title) VALUES
(13,1,'Professor'),(14,3,'Professor'),(15,4,'Associate Professor');

INSERT INTO Company_Rep (person_id, company_name, sector, position, location) VALUES
(16,'AutoDrive Systems GmbH','Automotive','Head of Research Partnerships','Stuttgart, Germany'),
(17,'TechNova Solutions','Information Technology','Talent Acquisition Manager','Cairo, Egypt');

INSERT INTO Topic_Provider (person_id) VALUES (9),(10),(13),(16);

INSERT INTO Interviewer (role, person_id) VALUES
('Panel Chair',9),('Academic Reviewer',10),('External Reviewer',13),('Industry Representative',16);
GO
INSERT INTO Student_Interest (person_id, interest) VALUES
(1,'Machine Learning'),(1,'Chess'),(2,'NLP'),(3,'Cybersecurity'),(4,'Game Development'),
(5,'Data Visualization'),(6,'Robotics'),(7,'Web Development'),(8,'Cloud Computing');

INSERT INTO Student_Skill (student_id, skill_id) VALUES
(1,1),(1,2),(1,4),(2,1),(2,4),(2,5),(3,1),(3,2),(3,3),(4,1),(4,2),(4,3),
(5,1),(5,5),(6,8),(6,6),(7,1),(7,2),(8,1),(8,3);

INSERT INTO Completed_Course (student_id, course_id) VALUES
(1,1),(1,2),(1,3),(1,4),(2,1),(2,2),(2,4),(2,5),(3,1),(3,2),(3,3),(3,4),
(4,1),(4,2),(4,3),(5,1),(5,2),(5,5),(6,7),(6,8),(7,1),(7,2),(7,3),(8,1),(8,2);

INSERT INTO GIU_Interest (academic_id, area_id) VALUES
(9,1),(9,3),(10,1),(10,2),(10,8),(11,5),(11,6),(12,7);

INSERT INTO PP_Interest (partner_prof_id, area_id) VALUES
(13,1),(13,5),(14,1),(14,2),(14,4),(15,5),(15,6);
GO
INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id) VALUES
('GIU-TUM Student Exchange Agreement','Semester exchange for CS and AI students','2025-01-01','2027-12-31','Active',2,9),      
('GIU-Stuttgart AI Research Collaboration','Joint research in ML and NLP','2025-09-01','2026-12-15','Active',3,10),             
('GIU-TU Berlin General MoU','General academic cooperation','2024-03-01','2026-11-30','Active',4,9),                           
('GIU-KIT Double Degree Agreement','Double degree in computer science','2026-01-01','2029-12-31','Active',5,10),               
('GIU-Stuttgart Exchange Agreement (2021)','Earlier exchange cooperation','2021-09-01','2025-08-31','Expired',3,9);            

INSERT INTO Mobility_Agreement (agreement_id, exchange_terms, double_degree_terms, seat_quota, tuition_arrangement) VALUES
(1,'One semester exchange, credits transferable',NULL,10,'Tuition waived at host university'),
(4,'Exchange option in semester 6','Two years at GIU and two years at KIT',4,'Tuition paid at home university'),
(5,'One semester exchange',NULL,6,'Tuition waived at host university');

INSERT INTO Mob_Agr_Program (agreement_id, program_id) VALUES (1,1),(1,2),(4,1),(4,3),(5,1);
INSERT INTO Mob_Agr_Semester (agreement_id, semester) VALUES (1,5),(1,6),(4,7),(4,8),(5,5);

INSERT INTO Research_Agreement (agreement_id, ip_terms, funding_framework) VALUES
(2,'Jointly owned IP, shared publication rights','Co-funded through DAAD and university budgets');
INSERT INTO Res_Agr_Area (agreement_id, area_id) VALUES (2,1),(2,2),(2,8);

INSERT INTO General_MoU (agreement_id, intent, collab_scope, renewal_terms) VALUES
(3,'Strengthen academic ties between GIU and TU Berlin','Guest lectures, visits and joint events','Renewable by mutual consent for 3 years');
GO
INSERT INTO Opportunity (title, description, type, status, app_open_date, app_close_date, capacity, location_mode, agreement_id, offered_by_rep_id) VALUES
('Deep Learning for Arabic NLP','Thesis on neural models for dialectal Arabic','Thesis','Open','2026-10-01','2027-01-15',3,'Hybrid',2,NULL),   
('Secure Database Architectures','Thesis on encrypted query processing','Thesis','Open','2026-10-15','2027-01-31',2,'Online',NULL,NULL),   
('Reinforcement Learning for Industrial Robots','Industry-sponsored robot control thesis','Thesis','Open','2026-10-10','2026-12-20',2,'On-site',NULL,16), 
('Business Analytics for Supply Chains','Thesis on demand forecasting','Thesis','Closed','2026-06-01','2026-09-30',1,'Online',NULL,NULL), 
('TUM Summer School in AI','Three-week AI summer school in Munich','Short Program','Open','2026-10-01','2026-11-18',20,'On-site',1,NULL), 
('Winter School in Data Science','Two-week winter school in Stuttgart','Short Program','Open','2026-10-20','2026-12-10',15,'Hybrid',NULL,NULL), 
('Exchange Semester at TUM - Spring 2027','One semester exchange at TU Munich','Mobility','Open','2026-10-01','2026-12-15',5,'On-site',1,NULL), 
('Double Degree in Computer Science at KIT','Two-year double degree track','Mobility','Open','2026-09-01','2026-12-31',2,'On-site',4,NULL),   
('Exchange Semester at Stuttgart - Spring 2026','One semester exchange at Stuttgart','Mobility','Closed','2025-11-01','2026-01-31',3,'On-site',5,NULL), 
('Industry Summer Internship at TechNova','Eight-week paid software internship','Short Program','Open','2026-10-15','2026-12-01',4,'Hybrid',NULL,17), 
('Cloud Robotics Platform','Thesis on cloud-connected robot fleets','Thesis','Open','2026-10-20','2027-01-10',2,'Online',NULL,NULL);   

INSERT INTO Opp_Language_Req (opp_id, language_req) VALUES
(1,'English B2'),(5,'English B2'),(7,'English B2'),(7,'German A2'),(8,'German B1'),(10,'English B2');

INSERT INTO Opp_Relevant_Date (opp_id, relevant_date) VALUES
(5,'2027-02-10'),(7,'2027-02-15'),(7,'2027-03-01'),(8,'2027-04-01');

INSERT INTO Opp_Field (opp_id, field_id) VALUES
(1,2),(1,5),(2,1),(3,3),(3,2),(4,4),(5,2),(6,5),(7,1),(8,1),(9,1),(10,1),(11,3);

INSERT INTO Opp_Eligible_Program (opp_id, program_id) VALUES
(1,1),(1,2),(1,5),(2,1),(3,3),(3,2),(4,4),(5,1),(5,2),(6,2),(6,5),
(7,1),(7,2),(8,1),(9,1),(10,1),(10,2),(10,4),(11,1),(11,3);

INSERT INTO Opp_Prereq_Course (opp_id, course_id) VALUES (1,4),(2,3),(3,8),(5,1),(7,2),(8,3);

INSERT INTO Opp_Skill (opp_id, skill_id) VALUES (1,1),(1,4),(2,2),(3,1),(3,8),(5,1),(7,3),(10,1),(10,2);
GO
INSERT INTO Thesis_Topic (opp_id, expected_outcomes, funding_info, travel_info, accommodation_info, provider_id, supervisor_id, co_supervisor_id) VALUES
(1,'Prototype model and a conference paper','DAAD stipend possible','One visit to Stuttgart','Guest housing at partner',9,9,14),
(2,'Reference architecture and benchmark',NULL,NULL,NULL,9,9,NULL),
(3,'Control policy tested in simulation and on a robot cell','Company stipend','Visit to company site','Provided by company',16,11,NULL),
(4,'Forecasting model for supply chains',NULL,NULL,NULL,10,12,14),
(11,'Open-source platform prototype',NULL,'One visit to Munich','Student dorm',13,10,13);

INSERT INTO Thesis_Area (opp_id, area_id) VALUES (1,1),(1,2),(2,3),(2,4),(3,5),(3,1),(4,7),(11,5),(11,1);

INSERT INTO Short_Program (opp_id, duration, location, hosting_arrangements, host_uni_id) VALUES
(5,'3 weeks','Munich, Germany','Student dorm accommodation',2),
(6,'2 weeks','Stuttgart, Germany','Hybrid delivery, dorm option',3),
(10,'8 weeks','Cairo, Egypt','Paid internship at company premises',1);

INSERT INTO Mobility_Program (opp_id, mobility_type, duration, sending_uni_id, host_uni_id) VALUES
(7,'Exchange','1 semester',1,2),(8,'Double Degree','4 semesters',1,5),(9,'Exchange','1 semester',1,3);
GO
INSERT INTO Application (app_date, status, decision_date, info, student_id, opp_id) VALUES
('2026-10-05','Accepted','2026-10-25','Strong ML background',1,1),   
('2026-10-08','Pending',NULL,'Interested in NLP',2,1),               
('2026-10-06','Rejected','2026-10-26','Applied for thesis',3,1),     
('2026-10-12','Pending',NULL,'Wants to study abroad',1,7),           
('2026-10-10','Accepted','2026-10-28','Exchange application',4,7),   
('2026-10-14','Pending',NULL,'Exchange application',5,7),            
('2026-10-22','Accepted','2026-11-02','Summer school application',2,5), 
('2026-10-30','Pending',NULL,'Summer school application',5,5),       
('2026-10-18','Pending',NULL,'Double degree application',3,8),       
('2025-12-05','Accepted','2026-01-20','Exchange application',7,9),   
('2025-12-06','Accepted','2026-01-20','Exchange application',8,9),   
('2026-10-25','Accepted','2026-11-03','Internship application',4,10),
('2026-10-20','Pending',NULL,'Robotics thesis',6,3),                 
('2026-10-28','Pending',NULL,'Database thesis',4,2),                 
('2026-11-01','Pending',NULL,'Winter school application',2,6);       

INSERT INTO Application_Document (app_id, doc_type, file_ref, upload_date) VALUES
(1,'CV','/docs/app1/cv.pdf','2026-10-05'),(1,'Transcript','/docs/app1/transcript.pdf','2026-10-05'),
(2,'CV','/docs/app2/cv.pdf','2026-10-08'),(3,'CV','/docs/app3/cv.pdf','2026-10-06'),
(5,'CV','/docs/app5/cv.pdf','2026-10-10'),(5,'Motivation Letter','/docs/app5/letter.pdf','2026-10-10'),
(7,'CV','/docs/app7/cv.pdf','2026-10-22'),(12,'CV','/docs/app12/cv.pdf','2026-10-25');

INSERT INTO Interview (date, time, location_mode, outcome, notes, app_id) VALUES
('2026-10-20','10:00','Online','Passed','Excellent technical discussion',1),  
('2026-11-12','11:00','Online',NULL,NULL,2),                                  
('2026-10-21','10:30','Online','Failed','Insufficient background',3),         
('2026-10-27','14:00','On-site','Passed','Motivated candidate',5),            
('2026-11-16','13:00','On-site',NULL,NULL,4),                                 
('2026-11-02','09:00','Online','Passed','Good fit for the internship',12);    

INSERT INTO Conducts_Interview (interviewer_id, interview_id) VALUES (1,1),(3,1),(1,2),(1,3),(2,4),(2,5),(4,6);
GO
INSERT INTO Participation (status, start_date, end_date, app_id) VALUES
('Completed','2026-02-15','2026-07-15',10), 
('Completed','2026-02-15','2026-07-15',11),  
('Planned','2027-02-15','2027-07-15',5),     
('Confirmed','2027-02-10','2027-03-03',7),  
('Confirmed','2027-06-15','2027-08-10',12);  

INSERT INTO Mobility (part_id, pre_travel_status, during_status, post_status, final_outcome, host_uni_id) VALUES
(1,'Completed','Completed','Completed','Successfully completed',3),
(2,'Completed','Completed','Completed','Successfully completed',3),
(3,'In Progress','Not Started','Not Started',NULL,2);

INSERT INTO Program_Participation (part_id, payment_status, visa_status, travel_status) VALUES
(4,'Paid','In Progress','Not Booked'),(5,'Not Required','Not Required','Not Required');

INSERT INTO Course_Equivalency (part_id, host_course_title, host_credits, transferred_credits, approval_status, giu_course_id) VALUES
(1,'Advanced Algorithms',6.0,5.0,'Approved',2),
(1,'Machine Vision',5.0,5.0,'Approved',4),
(2,'Database Systems II',6.0,6.0,'Approved',3),
(2,'German for Engineers',3.0,3.0,'Pending',NULL);
GO
INSERT INTO Professor_Visit (start_date, end_date, purpose, travel_arr, accommodation_arr, status, follow_up_report, partner_prof_id, host_faculty_id, coordinator_id, agreement_id) VALUES
('2026-11-23','2026-11-27','Guest lectures and research planning','Flight booked by GIU','GIU guest house','Scheduled',NULL,13,1,9,1),
('2026-09-14','2026-09-18','Kick-off of joint NLP project','Flight booked by GIU','Hotel in Cairo','Completed','Visit completed successfully; joint supervision agreed.',14,1,10,2),
('2027-01-18','2027-01-22','Discuss robotics collaboration','To be arranged','To be arranged','Requested',NULL,15,2,9,3);

INSERT INTO Visit_Outcome (visit_id, outcome) VALUES
(2,'Signed joint supervision memorandum'),(2,'Agreed on two joint thesis topics');

INSERT INTO Agenda_Item (visit_id, seq_no, activity_type, title, date_time, location, audience) VALUES
(1,1,'Meeting','Welcome by the Dean','2026-11-23T09:30:00','Dean Office','Faculty Management'),
(1,2,'Lecture','Guest lecture: Trends in AI Research','2026-11-23T11:00:00','Hall A','Students'),
(1,3,'Workshop','Joint research workshop','2026-11-24T10:00:00','Lab 3','Researchers'),
(2,1,'Meeting','Project kick-off','2026-09-14T10:00:00','Meeting Room 2','Project Team'),
(2,2,'Seminar','Open seminar on neural MT','2026-09-15T12:00:00','Hall B','Students and Staff');
GO
INSERT INTO Research_Project (title, description, status, start_date, end_date, res_agreement_id) VALUES
('Arabic-German Neural Machine Translation','Neural MT for dialectal Arabic and German','Active','2026-01-15','2027-06-30',2),
('Secure Federated Learning for Healthcare','Privacy-preserving learning across hospitals','Active','2026-03-01','2027-02-28',2),
('Pilot Data Lake','Prototype data lake for research data','Completed','2025-10-01','2026-06-30',2);

INSERT INTO Project_Deadline (project_id, deadline) VALUES
(1,'2026-11-30'),(1,'2026-12-15'),(2,'2026-11-20'),(2,'2027-01-31'),(3,'2026-06-30');

INSERT INTO Project_Area (project_id, area_id) VALUES (1,1),(1,2),(2,1),(2,4),(3,8);

INSERT INTO GIU_Participates (academic_id, project_id, role) VALUES
(10,1,'Principal Investigator'),(9,1,'Co-Investigator'),(9,2,'Principal Investigator'),(10,3,'Principal Investigator');

INSERT INTO PP_Participates (partner_prof_id, project_id, role) VALUES
(14,1,'Co-Investigator'),(14,2,'Collaborator'),(13,1,'Advisor');

INSERT INTO Research_Output (type, title, date, reference, status, project_id) VALUES
('Publication','Neural MT for Dialectal Arabic','2026-08-20','doi:10.0000/giu.2026.001','Published',1),
('Dataset','Parallel Arabic-German Corpus','2026-06-01','https://data.example/corpus1','Released',1),
('Report','Privacy-Preserving Training Interim Report','2026-09-15','GIU-RPT-2026-14','Submitted',2),
('Deliverable','Data Lake Prototype','2026-06-25','GIU-DEL-2026-02','Accepted',3);

INSERT INTO Funding_Opportunity (name, agency, type, amount, deadline, eligibility_conditions, status) VALUES
('DAAD Research Grant','DAAD','Research',50000.00,'2027-01-15','Joint German-Egyptian research teams','Open'),
('Erasmus+ Student Mobility Grant','European Commission','Mobility',3000.00,'2026-12-20','Enrolled students on exchange','Open'),
('DAAD Scholarship for Master Students','DAAD','Scholarship',12000.00,'2026-11-30','Master students with GPA above 3.0','Open'),
('Horizon Europe Cluster 4','European Commission','Research',200000.00,'2026-03-15','Consortium of at least three partners','Closed');

INSERT INTO Project_Targets_Fund (project_id, fund_id) VALUES (1,1),(2,1),(2,4);
INSERT INTO Fund_Supports_Mobility (fund_id, part_id) VALUES (2,1),(2,2),(2,3);
GO
INSERT INTO Notification (message, [timestamp], category, urgency, read_status, recipient_id) VALUES
('Your application to Deep Learning for Arabic NLP was accepted.','2026-10-25T12:00:00','Application','High',0,1),
('Your application to Deep Learning for Arabic NLP was rejected.','2026-10-26T12:00:00','Application','High',1,3),
('Your exchange application to TUM was accepted.','2026-10-28T15:30:00','Application','High',0,4),
('Interview scheduled on 2026-11-12 at 11:00.','2026-11-05T09:00:00','Interview','Normal',0,2),
('Applications for Exchange Semester at TUM close soon.','2026-11-08T08:00:00','Deadline','Normal',0,5),
('Visit agenda for Prof. Klaus Weber has been published.','2026-11-06T10:00:00','Visit','Normal',0,9),
('A new visit request is awaiting your review.','2026-11-07T14:00:00','Visit','Low',1,9),
('Your thesis topic received a new application.','2026-10-28T16:00:00','Application','Normal',0,9),
('Your placement has a new applicant.','2026-10-25T17:00:00','Application','Normal',0,17);
GO
