using System.Data;
using System.Security.Claims;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;

namespace GIUGermanyConnect.Pages.Research;

[Authorize(Roles = "GIU Academic,Partner Professor")]
public class ResearchIndexModel(SqlDataService database) : PageModel
{
    public List<ProjectRow> Projects { get; private set; } = [];
    public List<LookupOption> ResearchAgreements { get; private set; } = [];
    public List<LookupOption> JoinableProjects { get; private set; } = [];
    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        if (User.IsInRole("GIU Academic"))
        {
            ResearchAgreements = await database.QueryOptionsAsync("SELECT ca.agreement_id, ca.title FROM Research_Agreement ra INNER JOIN Cooperation_Agreement ca ON ca.agreement_id = ra.agreement_id ORDER BY ca.title", cancellationToken: cancellationToken);
        }
        if (User.IsInRole("Partner Professor"))
        {
            var id = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
            Projects = await database.QueryAsync("SELECT project_id, project, my_role, status, research_areas, number_of_outputs FROM dbo.ViewMyResearchProjects(@person_id)", r => new ProjectRow(r.GetInt32(0), r.GetString(1), r.GetString(2), r.GetString(3), r.IsDBNull(4) ? "-" : r.GetString(4), r.GetInt32(5)), parameters: [new SqlParameter("@person_id", SqlDbType.Int) { Value = id }], cancellationToken: cancellationToken);
            JoinableProjects = await database.QueryOptionsAsync("SELECT rp.project_id, rp.title FROM Research_Project rp WHERE NOT EXISTS (SELECT 1 FROM PP_Participates pp WHERE pp.project_id = rp.project_id AND pp.partner_prof_id = @person_id) ORDER BY rp.title", [I("@person_id", id)], cancellationToken);
        }
    }
    public Task<IActionResult> OnPostCreateAsync(string title, string description, DateTime startDate, DateTime endDate, int? researchAgreementId, CancellationToken cancellationToken)
    {
        if (!User.IsInRole("GIU Academic")) return Task.FromResult<IActionResult>(Forbid());
        var id = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
        return ExecuteAsync("CreateResearchProject", [P("@title", title), P("@description", description), D("@start_date", startDate), D("@end_date", endDate), N("@res_agreement_id", researchAgreementId), I("@academic_id", id)], "Research project created successfully.", cancellationToken);
    }
    public Task<IActionResult> OnPostJoinAsync(int projectId, string role, CancellationToken cancellationToken)
    {
        if (!User.IsInRole("Partner Professor")) return Task.FromResult<IActionResult>(Forbid());
        var id = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
        return ExecuteAsync("JoinResearchProject", [I("@partner_prof_id", id), I("@project_id", projectId), P("@role", role)], "Joined research project successfully.", cancellationToken);
    }
    private async Task<IActionResult> ExecuteAsync(string procedure, IEnumerable<SqlParameter> parameters, string success, CancellationToken cancellationToken) { try { await database.ExecuteAsync(procedure, CommandType.StoredProcedure, parameters, cancellationToken); TempData["Success"] = success; } catch (DatabaseOperationException e) { TempData["Error"] = e.Message; } return RedirectToPage(); }
    private static SqlParameter P(string n, string? v) => new(n, SqlDbType.VarChar, 1000) { Value = v ?? (object)DBNull.Value };
    private static SqlParameter I(string n, int v) => new(n, SqlDbType.Int) { Value = v };
    private static SqlParameter N(string n, int? v) => new(n, SqlDbType.Int) { Value = v ?? (object)DBNull.Value };
    private static SqlParameter D(string n, DateTime v) => new(n, SqlDbType.Date) { Value = v.Date };
    public sealed record ProjectRow(int Id, string Title, string Role, string Status, string Areas, int Outputs);
}
