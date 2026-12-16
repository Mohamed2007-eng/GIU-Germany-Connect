# Relational Schema

The relational schema of GIU Germany Connect, mapped from the [EERD](EERD.pdf).
Multivalued attributes and many-to-many relationships have their own tables.

> The website later added `User_Account` (logins and roles) and `Person.profile_picture_path`. They are in `Tables.sql` but not in this design.

## People and Roles

- **Person**(person_id, full_name, email, phone, account_status)
- **Student**(person_id, student_no, current_semester, gpa, language_level, cv, program_id)
  - `person_id` → `Person.person_id`
  - `program_id` → `Program.program_id`
- **Student_Interest**(person_id, interest)
  - `person_id` → `Student.person_id`
- **GIU_Academic**(person_id, academic_rank, dept_id)
  - `person_id` → `Person.person_id`
  - `dept_id` → `Department.dept_id`
- **Partner_Professor**(person_id, title, pdept_id)
  - `person_id` → `Person.person_id`
  - `pdept_id` → `Partner_Department.pdept_id`
- **Company_Rep**(person_id, company_name, sector, position, location)
  - `person_id` → `Person.person_id`
- **Interviewer**(interviewer_id, role, person_id)
  - `person_id` → `Person.person_id`
- **Topic_Provider**(person_id)
  - `person_id` → `Person.person_id`
- **Notification**(notif_id, message, timestamp, category, urgency, read_status, recipient_id)
  - `recipient_id` → `Person.person_id`

## Academic Structure

- **Faculty**(faculty_id, name, description)
- **Department**(dept_id, name, description, faculty_id)
  - `faculty_id` → `Faculty.faculty_id`
- **Program**(program_id, name, degree_level, total_credit_hours, description, dept_id)
  - `dept_id` → `Department.dept_id`
- **Course**(course_id, code, title, credit_hours, level, program_id)
  - `program_id` → `Program.program_id`
- **Prerequisite**(course_id, prereq_course_id)
  - `course_id` → `Course.course_id`
  - `prereq_course_id` → `Course.course_id`
- **Field**(field_id, name, description)
- **Research_Area**(area_id, name, description, field_id)
  - `field_id` → `Field.field_id`
- **Skill**(skill_id, name, category, description)
- **Program_Field**(program_id, field_id)
  - `program_id` → `Program.program_id`
  - `field_id` → `Field.field_id`
- **Completed_Course**(student_id, course_id)
  - `student_id` → `Student.person_id`
  - `course_id` → `Course.course_id`
- **Student_Skill**(student_id, skill_id)
  - `student_id` → `Student.person_id`
  - `skill_id` → `Skill.skill_id`
- **GIU_Interest**(academic_id, area_id)
  - `academic_id` → `GIU_Academic.person_id`
  - `area_id` → `Research_Area.area_id`
- **PP_Interest**(partner_prof_id, area_id)
  - `partner_prof_id` → `Partner_Professor.person_id`
  - `area_id` → `Research_Area.area_id`

## Universities and Partners

- **University**(uni_id, name, country, city, description)
- **GIU**(uni_id)
  - `uni_id` → `University.uni_id`
- **Partner_University**(uni_id, partnership_status, contact_info)
  - `uni_id` → `University.uni_id`
- **Partner_Department**(pdept_id, name, description, partner_uni_id)
  - `partner_uni_id` → `Partner_University.uni_id`
- **Partner_Program**(pprog_id, name, degree_level, description, pdept_id)
  - `pdept_id` → `Partner_Department.pdept_id`
- **Partner_Program_Field**(pprog_id, field_id)
  - `pprog_id` → `Partner_Program.pprog_id`
  - `field_id` → `Field.field_id`

## Cooperation Agreements

- **Cooperation_Agreement**(agreement_id, title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
  - `partner_uni_id` → `Partner_University.uni_id`
  - `coordinator_id` → `GIU_Academic.person_id`
- **Mobility_Agreement**(agreement_id, exchange_terms, double_degree_terms, seat_quota, tuition_arrangement)
  - `agreement_id` → `Cooperation_Agreement.agreement_id`
- **Mob_Agr_Semester**(agreement_id, semester)
  - `agreement_id` → `Mobility_Agreement.agreement_id`
- **Mob_Agr_Program**(agreement_id, program_id)
  - `agreement_id` → `Mobility_Agreement.agreement_id`
  - `program_id` → `Program.program_id`
- **Research_Agreement**(agreement_id, ip_terms, funding_framework)
  - `agreement_id` → `Cooperation_Agreement.agreement_id`
- **Res_Agr_Area**(agreement_id, area_id)
  - `agreement_id` → `Research_Agreement.agreement_id`
  - `area_id` → `Research_Area.area_id`
- **General_MoU**(agreement_id, intent, collab_scope, renewal_terms)
  - `agreement_id` → `Cooperation_Agreement.agreement_id`

## Opportunities

- **Opportunity**(opp_id, title, description, type, status, app_open_date, app_close_date, capacity, location_mode, agreement_id, offered_by_rep_id)
  - `agreement_id` → `Cooperation_Agreement.agreement_id`
  - `offered_by_rep_id` → `Company_Rep.person_id`
- **Opp_Language_Req**(opp_id, language_req)
  - `opp_id` → `Opportunity.opp_id`
- **Opp_Relevant_Date**(opp_id, relevant_date)
  - `opp_id` → `Opportunity.opp_id`
- **Opp_Field**(opp_id, field_id)
  - `opp_id` → `Opportunity.opp_id`
  - `field_id` → `Field.field_id`
- **Opp_Eligible_Program**(opp_id, program_id)
  - `opp_id` → `Opportunity.opp_id`
  - `program_id` → `Program.program_id`
- **Opp_Prereq_Course**(opp_id, course_id)
  - `opp_id` → `Opportunity.opp_id`
  - `course_id` → `Course.course_id`
- **Opp_Skill**(opp_id, skill_id)
  - `opp_id` → `Opportunity.opp_id`
  - `skill_id` → `Skill.skill_id`
- **Thesis_Topic**(opp_id, expected_outcomes, funding_info, travel_info, accommodation_info, provider_id, supervisor_id, co_supervisor_id)
  - `opp_id` → `Opportunity.opp_id`
  - `provider_id` → `Topic_Provider.person_id`
  - `supervisor_id` → `GIU_Academic.person_id`
  - `co_supervisor_id` → `Partner_Professor.person_id`
- **Thesis_Area**(opp_id, area_id)
  - `opp_id` → `Thesis_Topic.opp_id`
  - `area_id` → `Research_Area.area_id`
- **Short_Program**(opp_id, duration, location, hosting_arrangements, host_uni_id)
  - `opp_id` → `Opportunity.opp_id`
  - `host_uni_id` → `University.uni_id`
- **Mobility_Program**(opp_id, mobility_type, duration, sending_uni_id, host_uni_id)
  - `opp_id` → `Opportunity.opp_id`
  - `sending_uni_id` → `University.uni_id`
  - `host_uni_id` → `University.uni_id`

## Applications and Interviews

- **Application**(app_id, app_date, status, decision_date, info, student_id, opp_id)
  - `student_id` → `Student.person_id`
  - `opp_id` → `Opportunity.opp_id`
- **Application_Document**(app_id, doc_type, file_ref, upload_date)
  - `app_id` → `Application.app_id`
- **Interview**(interview_id, date, time, location_mode, outcome, notes, app_id)
  - `app_id` → `Application.app_id`
- **Conducts_Interview**(interviewer_id, interview_id)
  - `interviewer_id` → `Interviewer.interviewer_id`
  - `interview_id` → `Interview.interview_id`

## Participation and Mobility

- **Participation**(part_id, status, start_date, end_date, app_id)
  - `app_id` → `Application.app_id`
- **Mobility**(part_id, pre_travel_status, during_status, post_status, final_outcome, host_uni_id)
  - `part_id` → `Participation.part_id`
  - `host_uni_id` → `University.uni_id`
- **Program_Participation**(part_id, payment_status, visa_status, travel_status)
  - `part_id` → `Participation.part_id`
- **Course_Equivalency**(part_id, host_course_title, host_credits, transferred_credits, approval_status, giu_course_id)
  - `part_id` → `Mobility.part_id`
  - `giu_course_id` → `Course.course_id`

## Visits, Research and Funding

- **Professor_Visit**(visit_id, start_date, end_date, purpose, travel_arr, accommodation_arr, status, follow_up_report, partner_prof_id, host_faculty_id, coordinator_id, agreement_id)
  - `partner_prof_id` → `Partner_Professor.person_id`
  - `host_faculty_id` → `Faculty.faculty_id`
  - `coordinator_id` → `GIU_Academic.person_id`
  - `agreement_id` → `Cooperation_Agreement.agreement_id`
- **Visit_Outcome**(visit_id, outcome)
  - `visit_id` → `Professor_Visit.visit_id`
- **Agenda_Item**(visit_id, seq_no, activity_type, title, date_time, location, audience)
  - `visit_id` → `Professor_Visit.visit_id`
- **Research_Project**(project_id, title, description, status, start_date, end_date, res_agreement_id)
  - `res_agreement_id` → `Research_Agreement.agreement_id`
- **Project_Deadline**(project_id, deadline)
  - `project_id` → `Research_Project.project_id`
- **Project_Area**(project_id, area_id)
  - `project_id` → `Research_Project.project_id`
  - `area_id` → `Research_Area.area_id`
- **GIU_Participates**(academic_id, project_id, role)
  - `academic_id` → `GIU_Academic.person_id`
  - `project_id` → `Research_Project.project_id`
- **PP_Participates**(partner_prof_id, project_id, role)
  - `partner_prof_id` → `Partner_Professor.person_id`
  - `project_id` → `Research_Project.project_id`
- **Research_Output**(output_id, type, title, date, reference, status, project_id)
  - `project_id` → `Research_Project.project_id`
- **Funding_Opportunity**(fund_id, name, agency, type, amount, deadline, eligibility_conditions, status)
- **Project_Targets_Fund**(project_id, fund_id)
  - `project_id` → `Research_Project.project_id`
  - `fund_id` → `Funding_Opportunity.fund_id`
- **Fund_Supports_Mobility**(fund_id, part_id)
  - `fund_id` → `Funding_Opportunity.fund_id`
  - `part_id` → `Mobility.part_id`
