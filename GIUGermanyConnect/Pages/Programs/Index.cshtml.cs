using System.Data;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;

namespace GIUGermanyConnect.Pages.Programs;

[Authorize(Roles = "Program Coordinator")]
public class ProgramsIndexModel(SqlDataService database) : PageModel
{
    [BindProperty(SupportsGet = true)] public int? OpportunityId { get; set; }
    public List<OpportunityOption> Opportunities { get; private set; } = [];
    public List<ApplicationRow> Applications { get; private set; } = [];
    public List<LookupOption> Programs { get; private set; } = [];
    public List<LookupOption> Fields { get; private set; } = [];
    public List<LookupOption> Courses { get; private set; } = [];
    public List<LookupOption> Skills { get; private set; } = [];
    public List<LookupOption> Universities { get; private set; } = [];
    public List<LookupOption> Agreements { get; private set; } = [];
    public List<LookupOption> PendingApplications { get; private set; } = [];
    public List<LookupOption> AcceptedApplications { get; private set; } = [];
    private const string AgreementDenied = "You can only link a program to an agreement you coordinate. Choose one from the list, or select No agreement.";
    private int CoordinatorId => int.Parse(User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value);

    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        Opportunities = await database.QueryAsync("SELECT DISTINCT o.opp_id, o.title FROM Opportunity o LEFT JOIN Cooperation_Agreement ca ON ca.agreement_id = o.agreement_id WHERE ca.coordinator_id = @coordinator_id OR o.agreement_id IS NULL ORDER BY o.title", r => new OpportunityOption(r.GetInt32(0), r.GetString(1)), parameters: [I("@coordinator_id", int.Parse(User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value))], cancellationToken: cancellationToken);
        Programs = await LoadOptionsAsync("SELECT program_id, name FROM Program ORDER BY name", cancellationToken);
        Fields = await LoadOptionsAsync("SELECT field_id, name FROM Field ORDER BY name", cancellationToken);
        Courses = await LoadOptionsAsync("SELECT course_id, code + ' - ' + title FROM Course ORDER BY code", cancellationToken);
        Skills = await LoadOptionsAsync("SELECT skill_id, name FROM Skill ORDER BY name", cancellationToken);
        Universities = await LoadOptionsAsync("SELECT uni_id, name FROM University ORDER BY name", cancellationToken);
        Agreements = await database.QueryOptionsAsync("SELECT agreement_id, title FROM Cooperation_Agreement WHERE coordinator_id = @coordinator_id ORDER BY title", [I("@coordinator_id", CoordinatorId)], cancellationToken);
        PendingApplications = await LoadApplicationOptionsAsync("a.status = 'Pending'", cancellationToken);
        // Only short and mobility programs have participation records, and each application can have one.
        AcceptedApplications = await LoadApplicationOptionsAsync("a.status = 'Accepted' AND o.type IN ('Short Program', 'Mobility') AND NOT EXISTS (SELECT 1 FROM Participation pt WHERE pt.app_id = a.app_id)", cancellationToken);
        if (OpportunityId is int opportunityId)
        {
            if (await OwnsOpportunityAsync(opportunityId, cancellationToken))
                Applications = await database.QueryAsync("SELECT app_id, student_name, program_name, gpa, application_date, status, uploaded_documents_count FROM dbo.ViewOpportunityApplications(@opp_id) ORDER BY application_date", r => new ApplicationRow(r.GetInt32(0), r.GetString(1), r.GetString(2), r.IsDBNull(3) ? null : r.GetDecimal(3), r.GetDateTime(4), r.GetString(5), r.GetInt32(6)), parameters: [I("@opp_id", opportunityId)], cancellationToken: cancellationToken);
        }
    }

    public Task<IActionResult> OnPostCreateAsync(string title, string description, DateTime openDate, DateTime closeDate, int capacity, int? agreementId, int hostUniversityId, string locationMode, string duration, string location, string hostingArrangements, CancellationToken cancellationToken) => ExecuteIfOwnedAsync(() => OwnsAgreementAsync(agreementId, cancellationToken), AgreementDenied, "CreateShortProgram", [P("@title", title), P("@description", description), D("@app_open_date", openDate), D("@app_close_date", closeDate), I("@capacity", capacity), P("@location_mode", locationMode), N("@agreement_id", agreementId), P("@duration", duration), P("@location", location), P("@hosting_arrangements", hostingArrangements), I("@host_uni_id", hostUniversityId)], "Short program created successfully.", cancellationToken);

    public Task<IActionResult> OnPostCreateMobilityAsync(string title, string description, DateTime openDate, DateTime closeDate, int capacity, string locationMode, int? agreementId, string mobilityType, string duration, int sendingUniversityId, int hostUniversityId, CancellationToken cancellationToken) => ExecuteIfOwnedAsync(() => OwnsAgreementAsync(agreementId, cancellationToken), AgreementDenied, "CreateMobilityProgram", [P("@title", title), P("@description", description), D("@app_open_date", openDate), D("@app_close_date", closeDate), I("@capacity", capacity), P("@location_mode", locationMode), N("@agreement_id", agreementId), P("@mobility_type", mobilityType), P("@duration", duration), I("@sending_uni_id", sendingUniversityId), I("@host_uni_id", hostUniversityId)], "Mobility program created successfully.", cancellationToken);

    public Task<IActionResult> OnPostEligibleProgramAsync(int opportunityId, int programId, CancellationToken cancellationToken) => LinkAsync("AddEligibleProgram", opportunityId, "@program_id", programId, cancellationToken);
    public Task<IActionResult> OnPostFieldAsync(int opportunityId, int fieldId, CancellationToken cancellationToken) => LinkAsync("AddOpportunityField", opportunityId, "@field_id", fieldId, cancellationToken);
    public Task<IActionResult> OnPostPrerequisiteAsync(int opportunityId, int courseId, CancellationToken cancellationToken) => LinkAsync("AddOpportunityPrerequisite", opportunityId, "@course_id", courseId, cancellationToken);
    public Task<IActionResult> OnPostSkillAsync(int opportunityId, int skillId, CancellationToken cancellationToken) => LinkAsync("AddRequiredSkill", opportunityId, "@skill_id", skillId, cancellationToken);

    public Task<IActionResult> OnPostLanguageAsync(int opportunityId, string languageRequirement, CancellationToken cancellationToken) => ExecuteForOpportunityAsync(opportunityId, "AddLanguageRequirement", [I("@opp_id", opportunityId), P("@language_req", languageRequirement)], "Language requirement added.", cancellationToken);
    public Task<IActionResult> OnPostRelevantDateAsync(int opportunityId, DateTime relevantDate, CancellationToken cancellationToken) => ExecuteForOpportunityAsync(opportunityId, "AddRelevantDate", [I("@opp_id", opportunityId), D("@relevant_date", relevantDate)], "Relevant date added.", cancellationToken);

    private Task<IActionResult> LinkAsync(string procedure, int opportunityId, string relatedLookupOption, int relatedId, CancellationToken cancellationToken) =>
        ExecuteForOpportunityAsync(opportunityId, procedure, [I("@opp_id", opportunityId), I(relatedLookupOption, relatedId)], "Opportunity requirement updated.", cancellationToken);

    private Task<List<LookupOption>> LoadApplicationOptionsAsync(string condition, CancellationToken cancellationToken) =>
        database.QueryOptionsAsync($"SELECT a.app_id, CONCAT('#', a.app_id, ' ', p.full_name, ' - ', o.title) FROM Application a INNER JOIN Opportunity o ON o.opp_id = a.opp_id INNER JOIN Person p ON p.person_id = a.student_id LEFT JOIN Cooperation_Agreement ca ON ca.agreement_id = o.agreement_id WHERE (ca.coordinator_id = @coordinator_id OR o.agreement_id IS NULL) AND {condition} ORDER BY a.app_id", [I("@coordinator_id", CoordinatorId)], cancellationToken);

    private async Task<List<LookupOption>> LoadOptionsAsync(string query, CancellationToken cancellationToken) =>
        await database.QueryAsync(query, r => new LookupOption(r.GetInt32(0), r.GetString(1)), cancellationToken: cancellationToken);
    public Task<IActionResult> OnPostDecisionAsync(int applicationId, string status, CancellationToken cancellationToken) => ExecuteForApplicationAsync(applicationId, "DecideApplication", [I("@app_id", applicationId), P("@status", status)], "Application decision saved successfully.", cancellationToken);
    public Task<IActionResult> OnPostInterviewAsync(int applicationId, DateTime date, TimeSpan time, string locationMode, CancellationToken cancellationToken) => ExecuteForApplicationAsync(applicationId, "ScheduleInterview", [I("@app_id", applicationId), D("@date", date), T("@time", time), P("@location_mode", locationMode)], "Interview scheduled successfully.", cancellationToken);
    public Task<IActionResult> OnPostParticipationAsync(int applicationId, DateTime startDate, DateTime endDate, CancellationToken cancellationToken) => ExecuteForApplicationAsync(applicationId, "CreateParticipation", [I("@app_id", applicationId), D("@start_date", startDate), D("@end_date", endDate)], "Participation created successfully.", cancellationToken);
    private Task<IActionResult> ExecuteForApplicationAsync(int applicationId, string procedure, IEnumerable<SqlParameter> parameters, string success, CancellationToken cancellationToken) =>
        ExecuteIfOwnedAsync(() => OwnsApplicationAsync(applicationId, cancellationToken), "Application not found, or it belongs to an opportunity you do not coordinate.", procedure, parameters, success, cancellationToken);

    private Task<IActionResult> ExecuteForOpportunityAsync(int opportunityId, string procedure, IEnumerable<SqlParameter> parameters, string success, CancellationToken cancellationToken) =>
        ExecuteIfOwnedAsync(() => OwnsOpportunityAsync(opportunityId, cancellationToken), "Opportunity not found, or you do not coordinate it.", procedure, parameters, success, cancellationToken);

    private async Task<IActionResult> ExecuteIfOwnedAsync(Func<Task<bool>> isOwnedAsync, string deniedMessage, string procedure, IEnumerable<SqlParameter> parameters, string success, CancellationToken cancellationToken)
    {
        try
        {
            if (!await isOwnedAsync())
            {
                TempData["Error"] = deniedMessage;
                return RedirectToSelection();
            }
        }
        catch (DatabaseOperationException e)
        {
            TempData["Error"] = e.Message;
            return RedirectToSelection();
        }
        return await ExecuteAsync(procedure, parameters, success, cancellationToken);
    }

    // Keeps the selected opportunity after a POST.
    private RedirectToPageResult RedirectToSelection() => RedirectToPage(new { OpportunityId });

    // Ownership rule: the coordinator's own agreements, or opportunities without an agreement.
    private async Task<bool> OwnsOpportunityAsync(int opportunityId, CancellationToken cancellationToken)
    {
        var owned = await database.QueryAsync("SELECT o.opp_id FROM Opportunity o LEFT JOIN Cooperation_Agreement ca ON ca.agreement_id = o.agreement_id WHERE o.opp_id = @opp_id AND (ca.coordinator_id = @coordinator_id OR o.agreement_id IS NULL)", r => r.GetInt32(0), parameters: [I("@opp_id", opportunityId), I("@coordinator_id", int.Parse(User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value))], cancellationToken: cancellationToken);
        return owned.Count > 0;
    }

    // A program linked to someone else's agreement would be hidden from its creator, so only own agreements are allowed.
    private async Task<bool> OwnsAgreementAsync(int? agreementId, CancellationToken cancellationToken)
    {
        if (agreementId is not int id) return true;
        var owned = await database.QueryAsync("SELECT agreement_id FROM Cooperation_Agreement WHERE agreement_id = @agreement_id AND coordinator_id = @coordinator_id", r => r.GetInt32(0), parameters: [I("@agreement_id", id), I("@coordinator_id", CoordinatorId)], cancellationToken: cancellationToken);
        return owned.Count > 0;
    }

    // Same ownership rule, reached through the application's opportunity.
    private async Task<bool> OwnsApplicationAsync(int applicationId, CancellationToken cancellationToken)
    {
        var owned = await database.QueryAsync("SELECT a.app_id FROM Application a INNER JOIN Opportunity o ON o.opp_id = a.opp_id LEFT JOIN Cooperation_Agreement ca ON ca.agreement_id = o.agreement_id WHERE a.app_id = @app_id AND (ca.coordinator_id = @coordinator_id OR o.agreement_id IS NULL)", r => r.GetInt32(0), parameters: [I("@app_id", applicationId), I("@coordinator_id", int.Parse(User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)!.Value))], cancellationToken: cancellationToken);
        return owned.Count > 0;
    }

    private async Task<IActionResult> ExecuteAsync(string procedure, IEnumerable<SqlParameter> parameters, string success, CancellationToken cancellationToken) { try { await database.ExecuteAsync(procedure, CommandType.StoredProcedure, parameters, cancellationToken); TempData["Success"] = success; } catch (DatabaseOperationException e) { TempData["Error"] = e.Message; } return RedirectToSelection(); }
    private static SqlParameter P(string n, string? v) => new(n, SqlDbType.VarChar, 1000) { Value = v ?? (object)DBNull.Value };
    private static SqlParameter I(string n, int v) => new(n, SqlDbType.Int) { Value = v };
    private static SqlParameter N(string n, int? v) => new(n, SqlDbType.Int) { Value = v ?? (object)DBNull.Value };
    private static SqlParameter D(string n, DateTime v) => new(n, SqlDbType.Date) { Value = v.Date };
    private static SqlParameter T(string n, TimeSpan v) => new(n, SqlDbType.Time) { Value = v };
    public sealed record OpportunityOption(int Id, string Title);
    public sealed record ApplicationRow(int Id, string StudentName, string ProgramName, decimal? Gpa, DateTime ApplicationDate, string Status, int DocumentsCount);
}
