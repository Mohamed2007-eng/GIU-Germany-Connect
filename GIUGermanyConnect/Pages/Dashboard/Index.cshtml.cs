using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace GIUGermanyConnect.Pages.Dashboard;

[Authorize(Roles = "Cooperation Coordinator,Program Coordinator")]
public class DashboardIndexModel(SqlDataService database) : PageModel
{
    public List<PartnerRow> Partners { get; private set; } = [];
    public List<FillRateRow> FillRates { get; private set; } = [];

    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        if (User.IsInRole("Cooperation Coordinator"))
        {
            Partners = await database.QueryAsync(
                "SELECT uni_id, university_name, country, city, active_agreements, number_of_opportunities, accepted_students, professor_visits, research_projects FROM dbo.GetPartnerDashboard() ORDER BY university_name",
                reader => new PartnerRow(reader.GetInt32(0), reader.GetString(1), reader.IsDBNull(2) ? "-" : reader.GetString(2), reader.IsDBNull(3) ? "-" : reader.GetString(3), reader.GetInt32(4), reader.GetInt32(5), reader.GetInt32(6), reader.GetInt32(7), reader.GetInt32(8)),
                cancellationToken: cancellationToken);
        }

        if (User.IsInRole("Program Coordinator"))
        {
            FillRates = await database.QueryAsync(
                "SELECT opp_id, title, type, capacity, accepted_applications, fill_percentage FROM dbo.GetOpportunityFillRates() ORDER BY title",
                reader => new FillRateRow(reader.GetInt32(0), reader.GetString(1), reader.GetString(2), reader.GetInt32(3), reader.GetInt32(4), reader.GetDecimal(5)),
                cancellationToken: cancellationToken);
        }
    }

    public sealed record PartnerRow(int Id, string Name, string Country, string City, int ActiveAgreements, int Opportunities, int AcceptedStudents, int Visits, int ResearchProjects);
    public sealed record FillRateRow(int Id, string Title, string Type, int Capacity, int Accepted, decimal FillPercentage);
}
