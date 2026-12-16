using System.Data;
using System.Security.Claims;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;

namespace GIUGermanyConnect.Pages.Partner;

[Authorize(Roles = "Partner Professor")]
public class PartnerVisitsModel(SqlDataService database) : PageModel
{
    [BindProperty(SupportsGet = true)] public int? VisitId { get; set; }
    public List<AgreementOption> Agreements { get; private set; } = [];
    public List<FacultyOption> Faculties { get; private set; } = [];
    public List<VisitRow> Visits { get; private set; } = [];
    public List<AgendaRow> Agenda { get; private set; } = [];
    private int PersonId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        Agreements = await database.QueryAsync("SELECT agreement_id, title FROM Cooperation_Agreement WHERE end_date >= CAST(GETDATE() AS date) ORDER BY title", r => new AgreementOption(r.GetInt32(0), r.GetString(1)), cancellationToken: cancellationToken);
        Faculties = await database.QueryAsync("SELECT faculty_id, name FROM Faculty ORDER BY name", r => new FacultyOption(r.GetInt32(0), r.GetString(1)), cancellationToken: cancellationToken);
        Visits = await database.QueryAsync("SELECT visit_id, purpose, start_date, end_date, status FROM Professor_Visit WHERE partner_prof_id = @person_id ORDER BY start_date DESC", r => new VisitRow(r.GetInt32(0), r.GetString(1), r.GetDateTime(2), r.GetDateTime(3), r.GetString(4)), parameters: [PersonParameter()], cancellationToken: cancellationToken);
        if (VisitId is int visitId && Visits.Any(visit => visit.Id == visitId))
        {
            Agenda = await database.QueryAsync("SELECT seq_no, activity_type, title, date_time, location, audience FROM dbo.ViewVisitAgenda(@visit_id)", r => new AgendaRow(r.GetInt32(0), r.GetString(1), r.GetString(2), r.GetDateTime(3), r.IsDBNull(4) ? string.Empty : r.GetString(4), r.IsDBNull(5) ? string.Empty : r.GetString(5)), parameters: [new SqlParameter("@visit_id", SqlDbType.Int) { Value = visitId }], cancellationToken: cancellationToken);
        }
    }

    public async Task<IActionResult> OnPostRequestAsync(int agreementId, int facultyId, DateTime startDate, DateTime endDate, string purpose, CancellationToken cancellationToken)
    {
        try
        {
            await database.ExecuteAsync("RequestVisit", CommandType.StoredProcedure, [
                new SqlParameter("@partner_prof_id", SqlDbType.Int) { Value = PersonId },
                new SqlParameter("@agreement_id", SqlDbType.Int) { Value = agreementId },
                new SqlParameter("@host_faculty_id", SqlDbType.Int) { Value = facultyId },
                new SqlParameter("@start_date", SqlDbType.Date) { Value = startDate.Date },
                new SqlParameter("@end_date", SqlDbType.Date) { Value = endDate.Date },
                new SqlParameter("@purpose", SqlDbType.VarChar, 300) { Value = purpose }
            ], cancellationToken);
            TempData["Success"] = "Visit request submitted.";
        }
        catch (DatabaseOperationException exception)
        {
            TempData["Error"] = exception.Message;
        }
        return RedirectToPage();
    }

    private SqlParameter PersonParameter() => new("@person_id", SqlDbType.Int) { Value = PersonId };
    public sealed record AgreementOption(int Id, string Title);
    public sealed record FacultyOption(int Id, string Name);
    public sealed record VisitRow(int Id, string Purpose, DateTime StartDate, DateTime EndDate, string Status);
    public sealed record AgendaRow(int Sequence, string Type, string Title, DateTime DateTime, string Location, string Audience);
}
