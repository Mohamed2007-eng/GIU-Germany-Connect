using System.Data;
using System.Security.Claims;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;

namespace GIUGermanyConnect.Pages.Research;

[Authorize(Roles = "Topic Provider")]
public class ThesisTopicsModel(SqlDataService database) : PageModel
{
    public List<TopicRow> Topics { get; private set; } = [];
    public List<IdName> Supervisors { get; private set; } = [];
    public List<IdName> CoSupervisors { get; private set; } = [];
    public List<IdName> Agreements { get; private set; } = [];
    public List<IdName> ResearchAreas { get; private set; } = [];
    private int ProviderId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        Topics = await database.QueryAsync("SELECT opp_id, topic, status, supervisor, co_supervisor, applications, accepted_students FROM dbo.ViewMySubmittedTopics(@provider_id)", r => new TopicRow(r.GetInt32(0), r.GetString(1), r.GetString(2), r.GetString(3), r.GetString(4), r.GetInt32(5), r.IsDBNull(6) ? 0 : r.GetInt32(6)), parameters: [new SqlParameter("@provider_id", SqlDbType.Int) { Value = ProviderId }], cancellationToken: cancellationToken);
        Supervisors = await LoadAsync("SELECT p.person_id, p.full_name FROM Person p INNER JOIN GIU_Academic ga ON ga.person_id = p.person_id ORDER BY full_name", cancellationToken);
        CoSupervisors = await LoadAsync("SELECT p.person_id, p.full_name FROM Person p INNER JOIN Partner_Professor pp ON pp.person_id = p.person_id ORDER BY full_name", cancellationToken);
        Agreements = await LoadAsync("SELECT agreement_id, title FROM Cooperation_Agreement WHERE end_date >= CAST(GETDATE() AS date) ORDER BY title", cancellationToken);
        ResearchAreas = await LoadAsync("SELECT area_id, name FROM Research_Area ORDER BY name", cancellationToken);
    }

    public async Task<IActionResult> OnPostSubmitAsync(string title, string description, DateTime openDate, DateTime closeDate, int capacity, string locationMode, int? agreementId, string? expectedOutcomes, string? fundingInfo, string? travelInfo, string? accommodationInfo, int supervisorId, int? coSupervisorId, CancellationToken cancellationToken)
    {
        try
        {
            await database.ExecuteAsync("SubmitThesisTopic", CommandType.StoredProcedure, [
                I("@provider_id", ProviderId), P("@title", title, 200), P("@description", description, 1000), D("@app_open_date", openDate), D("@app_close_date", closeDate), I("@capacity", capacity), P("@location_mode", locationMode, 30), N("@agreement_id", agreementId), P("@expected_outcomes", expectedOutcomes, 500), P("@funding_info", fundingInfo, 300), P("@travel_info", travelInfo, 300), P("@accommodation_info", accommodationInfo, 300), I("@supervisor_id", supervisorId), N("@co_supervisor_id", coSupervisorId)
            ], cancellationToken);
            TempData["Success"] = "Thesis topic submitted successfully.";
        }
        catch (DatabaseOperationException exception) { TempData["Error"] = exception.Message; }
        return RedirectToPage();
    }

    public async Task<IActionResult> OnPostAreaAsync(int opportunityId, int areaId, CancellationToken cancellationToken)
    {
        try
        {
            var ownedTopic = await database.QueryAsync("SELECT opp_id FROM Thesis_Topic WHERE opp_id = @opp_id AND provider_id = @provider_id", r => r.GetInt32(0), parameters: [I("@opp_id", opportunityId), I("@provider_id", ProviderId)], cancellationToken: cancellationToken);
            if (ownedTopic.Count == 0) { TempData["Error"] = "You can only update research areas for your own topics."; return RedirectToPage(); }
            await database.ExecuteAsync("AddThesisArea", CommandType.StoredProcedure, [I("@opp_id", opportunityId), I("@area_id", areaId)], cancellationToken);
            TempData["Success"] = "Research area added to your thesis topic.";
        }
        catch (DatabaseOperationException exception) { TempData["Error"] = exception.Message; }
        return RedirectToPage();
    }

    private async Task<List<IdName>> LoadAsync(string query, CancellationToken cancellationToken) => await database.QueryAsync(query, r => new IdName(r.GetInt32(0), r.GetString(1)), cancellationToken: cancellationToken);
    private static SqlParameter P(string name, string? value, int size) => new(name, SqlDbType.VarChar, size) { Value = value ?? (object)DBNull.Value };
    private static SqlParameter I(string name, int value) => new(name, SqlDbType.Int) { Value = value };
    private static SqlParameter N(string name, int? value) => new(name, SqlDbType.Int) { Value = value ?? (object)DBNull.Value };
    private static SqlParameter D(string name, DateTime value) => new(name, SqlDbType.Date) { Value = value.Date };
    public sealed record IdName(int Id, string Name);
    public sealed record TopicRow(int Id, string Title, string Status, string Supervisor, string CoSupervisor, int Applications, int AcceptedStudents);
}
