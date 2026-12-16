using System.Data;
using System.Security.Claims;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;

namespace GIUGermanyConnect.Pages.Student;

[Authorize(Roles = "Student")]
public class StudentOpportunitiesModel(SqlDataService database) : PageModel
{
    [BindProperty(SupportsGet = true)] public string? Type { get; set; }
    [BindProperty(SupportsGet = true)] public bool EligibleOnly { get; set; }
    [BindProperty(SupportsGet = true)] public int? OpportunityId { get; set; }
    public List<OpportunityRow> Opportunities { get; private set; } = [];
    public List<ApplicationRow> Applications { get; private set; } = [];
    public OpportunityDetail? SelectedOpportunity { get; private set; }
    private int StudentId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        var type = string.IsNullOrWhiteSpace(Type) || Type == "All" ? null : Type;
        Opportunities = await database.QueryAsync("SELECT o.opp_id, o.opportunity, o.type, o.location_mode, o.closing_date, o.remaining_seats, CAST(CASE WHEN e.opp_id IS NULL THEN 0 ELSE 1 END AS BIT) AS is_eligible FROM dbo.BrowseOpenOpportunities(@type) o LEFT JOIN dbo.ViewEligibleOpportunities(@student_id) e ON e.opp_id = o.opp_id WHERE @eligible_only = 0 OR e.opp_id IS NOT NULL ORDER BY o.closing_date", r => new OpportunityRow(r.GetInt32(0), r.GetString(1), r.GetString(2), r.GetString(3), r.GetDateTime(4), r.GetInt32(5), r.GetBoolean(6)), parameters: [new SqlParameter("@student_id", SqlDbType.Int) { Value = StudentId }, new SqlParameter("@type", SqlDbType.VarChar, 30) { Value = type ?? (object)DBNull.Value }, new SqlParameter("@eligible_only", SqlDbType.Bit) { Value = EligibleOnly }], cancellationToken: cancellationToken);
        Applications = await database.QueryAsync("SELECT app_id, opportunity, type, application_date, status, next_interview FROM dbo.ViewMyApplications(@student_id)", r => new ApplicationRow(r.GetInt32(0), r.GetString(1), r.GetString(2), r.GetDateTime(3), r.GetString(4), r.IsDBNull(5) ? null : r.GetDateTime(5)), parameters: [new SqlParameter("@student_id", SqlDbType.Int) { Value = StudentId }], cancellationToken: cancellationToken);
        if (OpportunityId is int opportunityId && Opportunities.Any(opportunity => opportunity.Id == opportunityId))
        {
            var details = await database.QueryAsync("SELECT opp_id, title, description, type, status, app_open_date, app_close_date, capacity, location_mode, expected_outcomes, funding_info, travel_info, accommodation_info, supervisor, co_supervisor, duration, program_location, hosting_arrangements, mobility_type, sending_university, host_university, fields, eligible_programs, prerequisite_courses, required_skills, language_requirements FROM dbo.ViewOpportunityDetails(@opp_id)", r => new OpportunityDetail(
                r.GetInt32(0), r.GetString(1), OptionalString(r, 2), r.GetString(3), r.GetString(4), r.GetDateTime(5), r.GetDateTime(6), r.GetInt32(7), r.GetString(8),
                OptionalString(r, 9), OptionalString(r, 10), OptionalString(r, 11), OptionalString(r, 12), OptionalString(r, 13), OptionalString(r, 14), OptionalString(r, 15), OptionalString(r, 16), OptionalString(r, 17), OptionalString(r, 18), OptionalString(r, 19), OptionalString(r, 20), OptionalString(r, 21), OptionalString(r, 22), OptionalString(r, 23), OptionalString(r, 24), OptionalString(r, 25)),
                parameters: [new SqlParameter("@opp_id", SqlDbType.Int) { Value = opportunityId }], cancellationToken: cancellationToken);
            SelectedOpportunity = details.SingleOrDefault();
        }
    }
    public Task<IActionResult> OnPostApplyAsync(int opportunityId, string? info, CancellationToken cancellationToken) => ExecuteAsync("SubmitApplication", [I("@student_id", StudentId), I("@opp_id", opportunityId), P("@info", info)], "Application submitted successfully.", cancellationToken);
    public Task<IActionResult> OnPostWithdrawAsync(int applicationId, CancellationToken cancellationToken) => ExecuteAsync("WithdrawApplication", [I("@app_id", applicationId), I("@student_id", StudentId)], "Application withdrawn successfully.", cancellationToken);
    private async Task<IActionResult> ExecuteAsync(string procedure, IEnumerable<SqlParameter> parameters, string success, CancellationToken cancellationToken) { try { await database.ExecuteAsync(procedure, CommandType.StoredProcedure, parameters, cancellationToken); TempData["Success"] = success; } catch (DatabaseOperationException e) { TempData["Error"] = e.Message; } return RedirectToPage(); }
    private static SqlParameter P(string n, string? v) => new(n, SqlDbType.VarChar, 500) { Value = v ?? (object)DBNull.Value };
    private static SqlParameter I(string n, int v) => new(n, SqlDbType.Int) { Value = v };
    private static string? OptionalString(Microsoft.Data.SqlClient.SqlDataReader reader, int ordinal) => reader.IsDBNull(ordinal) ? null : reader.GetString(ordinal);
    public sealed record OpportunityRow(int Id, string Title, string Type, string Location, DateTime ClosingDate, int RemainingSeats, bool IsEligible);
    public sealed record ApplicationRow(int Id, string Title, string Type, DateTime ApplicationDate, string Status, DateTime? NextInterview);
    public sealed record OpportunityDetail(int Id, string Title, string? Description, string Type, string Status, DateTime OpenDate, DateTime CloseDate, int Capacity, string LocationMode, string? ExpectedOutcomes, string? Funding, string? Travel, string? Accommodation, string? Supervisor, string? CoSupervisor, string? Duration, string? ProgramLocation, string? HostingArrangements, string? MobilityType, string? SendingUniversity, string? HostUniversity, string? Fields, string? EligiblePrograms, string? Prerequisites, string? RequiredSkills, string? LanguageRequirements);
}
