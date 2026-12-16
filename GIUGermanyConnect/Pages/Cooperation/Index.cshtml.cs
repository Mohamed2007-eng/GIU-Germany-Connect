using System.Data;
using System.Security.Claims;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;

namespace GIUGermanyConnect.Pages.Cooperation;

[Authorize(Roles = "Cooperation Coordinator")]
public class CooperationIndexModel(SqlDataService database) : PageModel
{
    [BindProperty(SupportsGet = true)] public int Days { get; set; } = 60;
    [BindProperty(SupportsGet = true)] public int? PartnerUniversityId { get; set; }
    [BindProperty(SupportsGet = true)] public int? VisitId { get; set; }
    public List<ExpiringAgreement> Expiring { get; private set; } = [];
    public List<PartnerActivity> PartnerHistory { get; private set; } = [];
    public List<VisitRow> Visits { get; private set; } = [];
    public List<AgendaRow> Agenda { get; private set; } = [];
    public List<LookupOption> PartnerUniversities { get; private set; } = [];
    public List<LookupOption> Agreements { get; private set; } = [];
    public List<LookupOption> Professors { get; private set; } = [];
    public List<LookupOption> Faculties { get; private set; } = [];
    public List<LookupOption> VisitOptions { get; private set; } = [];
    private int CoordinatorId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        PartnerUniversities = await database.QueryOptionsAsync("SELECT u.uni_id, u.name FROM Partner_University pu INNER JOIN University u ON u.uni_id = pu.uni_id ORDER BY u.name", cancellationToken: cancellationToken);
        Agreements = await database.QueryOptionsAsync("SELECT agreement_id, CONCAT(title, ' (', status, ')') FROM Cooperation_Agreement ORDER BY title", cancellationToken: cancellationToken);
        Professors = await database.QueryOptionsAsync("SELECT p.person_id, CONCAT(p.full_name, ' - ', u.name) FROM Partner_Professor pp INNER JOIN Person p ON p.person_id = pp.person_id LEFT JOIN Partner_Department pd ON pd.pdept_id = pp.pdept_id LEFT JOIN University u ON u.uni_id = pd.partner_uni_id ORDER BY p.full_name", cancellationToken: cancellationToken);
        Faculties = await database.QueryOptionsAsync("SELECT faculty_id, name FROM Faculty ORDER BY name", cancellationToken: cancellationToken);
        VisitOptions = await database.QueryOptionsAsync("SELECT pv.visit_id, CONCAT('#', pv.visit_id, ' ', p.full_name, ' (', CONVERT(VARCHAR(10), pv.start_date, 23), ')') FROM Professor_Visit pv INNER JOIN Person p ON p.person_id = pv.partner_prof_id WHERE pv.coordinator_id = @coordinator_id ORDER BY pv.start_date DESC", [I("@coordinator_id", CoordinatorId)], cancellationToken);
        var days = Days <= 0 ? 60 : Days;
        Expiring = await database.QueryAsync("SELECT agreement_id, title, partner_university, agreement_type, end_date, days_remaining FROM dbo.GetExpiringAgreements(@days_ahead) ORDER BY end_date", r => new ExpiringAgreement(r.GetInt32(0), r.GetString(1), r.GetString(2), r.IsDBNull(3) ? "-" : r.GetString(3), r.GetDateTime(4), r.GetInt32(5)), parameters: [new SqlParameter("@days_ahead", SqlDbType.Int) { Value = days }], cancellationToken: cancellationToken);
        Visits = await database.QueryAsync("SELECT v.visit_id, v.visiting_professor, ISNULL(pv.purpose, '-'), v.start_date, v.end_date, v.status FROM dbo.ViewMyCoordinatedVisits(@coordinator_id) v INNER JOIN Professor_Visit pv ON pv.visit_id = v.visit_id ORDER BY v.start_date DESC", r => new VisitRow(r.GetInt32(0), r.GetString(1), r.GetString(2), r.GetDateTime(3), r.GetDateTime(4), r.GetString(5)), parameters: [I("@coordinator_id", CoordinatorId)], cancellationToken: cancellationToken);
        if (PartnerUniversityId is int partnerUniversityId)
        {
            PartnerHistory = await database.QueryAsync("SELECT activity_type, title, start_date, end_date, status, agreement_id FROM dbo.ViewPartnerHistory(@partner_uni_id) ORDER BY start_date DESC", r => new PartnerActivity(r.GetString(0), r.GetString(1), r.GetDateTime(2), r.GetDateTime(3), r.GetString(4), r.GetInt32(5)), parameters: [I("@partner_uni_id", partnerUniversityId)], cancellationToken: cancellationToken);
        }
        if (VisitId is int visitId)
        {
            Agenda = await database.QueryAsync("SELECT seq_no, activity_type, title, date_time, location, audience FROM dbo.ViewVisitAgenda(@visit_id)", r => new AgendaRow(r.GetInt32(0), r.GetString(1), r.GetString(2), r.GetDateTime(3), r.IsDBNull(4) ? string.Empty : r.GetString(4), r.IsDBNull(5) ? string.Empty : r.GetString(5)), parameters: [I("@visit_id", visitId)], cancellationToken: cancellationToken);
        }
    }

    public async Task<IActionResult> OnPostAgreementAsync(string title, string scope, DateTime startDate, DateTime endDate, int partnerUniversityId, string exchangeTerms, int seatQuota, string tuitionArrangement, CancellationToken cancellationToken) => await ExecuteAsync("CreateMobilityAgreement", [P("@title", title), P("@scope", scope), D("@start_date", startDate), D("@end_date", endDate), I("@partner_uni_id", partnerUniversityId), I("@coordinator_id", CoordinatorId), P("@exchange_terms", exchangeTerms), P("@double_degree_terms", null), I("@seat_quota", seatQuota), P("@tuition_arrangement", tuitionArrangement)], cancellationToken);

    public async Task<IActionResult> OnPostStatusAsync(int agreementId, string status, CancellationToken cancellationToken) => await ExecuteAsync("UpdateAgreementStatus", [I("@agreement_id", agreementId), P("@status", status)], cancellationToken);

    public async Task<IActionResult> OnPostVisitAsync(int partnerProfessorId, int facultyId, int agreementId, DateTime startDate, DateTime endDate, string purpose, string travelArrangements, string accommodation, CancellationToken cancellationToken) => await ExecuteAsync("ScheduleProfessorVisit", [I("@partner_prof_id", partnerProfessorId), I("@host_faculty_id", facultyId), I("@coordinator_id", CoordinatorId), I("@agreement_id", agreementId), D("@start_date", startDate), D("@end_date", endDate), P("@purpose", purpose), P("@travel_arr", travelArrangements), P("@accommodation_arr", accommodation)], cancellationToken);

    public Task<IActionResult> OnPostAgendaAsync(int visitId, string activityType, string title, DateTime dateTime, string location, string audience, CancellationToken cancellationToken) => ExecuteAsync("AddAgendaItem", [I("@visit_id", visitId), P("@activity_type", activityType), P("@title", title), new SqlParameter("@date_time", SqlDbType.DateTime) { Value = dateTime }, P("@location", location), P("@audience", audience)], cancellationToken);

    public Task<IActionResult> OnPostNotifyAgendaAsync(int visitId, CancellationToken cancellationToken) => ExecuteAsync("NotifyVisitAgenda", [I("@visit_id", visitId)], cancellationToken);

    public Task<IActionResult> OnPostVisitStatusAsync(int visitId, string status, CancellationToken cancellationToken) => ExecuteAsync("UpdateVisitStatus", [I("@visit_id", visitId), P("@status", status)], cancellationToken);

    private async Task<IActionResult> ExecuteAsync(string procedure, IEnumerable<SqlParameter> parameters, CancellationToken cancellationToken)
    {
        try { await database.ExecuteAsync(procedure, CommandType.StoredProcedure, parameters, cancellationToken); TempData["Success"] = "The cooperation action completed successfully."; }
        catch (DatabaseOperationException exception) { TempData["Error"] = exception.Message; }
        return RedirectToPage();
    }
    private static SqlParameter P(string name, string? value) => new(name, SqlDbType.VarChar, 500) { Value = value ?? (object)DBNull.Value };
    private static SqlParameter I(string name, int value) => new(name, SqlDbType.Int) { Value = value };
    private static SqlParameter D(string name, DateTime value) => new(name, SqlDbType.Date) { Value = value.Date };
    public sealed record ExpiringAgreement(int Id, string Title, string Partner, string Type, DateTime EndDate, int DaysRemaining);
    public sealed record PartnerActivity(string Type, string Title, DateTime StartDate, DateTime EndDate, string Status, int AgreementId);
    public sealed record VisitRow(int VisitId, string Professor, string Purpose, DateTime StartDate, DateTime EndDate, string Status);
    public sealed record AgendaRow(int Sequence, string Type, string Title, DateTime DateTime, string Location, string Audience);
}
