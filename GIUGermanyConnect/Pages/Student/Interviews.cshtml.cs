using System.Data;
using System.Security.Claims;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;

namespace GIUGermanyConnect.Pages.Student;

[Authorize(Roles = "Student")]
public class StudentInterviewsModel(SqlDataService database) : PageModel
{
    public List<InterviewRow> Interviews { get; private set; } = [];
    public List<ParticipationRow> Participations { get; private set; } = [];
    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        var id = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
        Interviews = await database.QueryAsync("SELECT interview_id, opportunity, interview_date, interview_time, mode, outcome, timing FROM dbo.ViewMyInterviews(@student_id)", r => new InterviewRow(r.GetInt32(0), r.GetString(1), r.GetDateTime(2), r.GetTimeSpan(3), r.GetString(4), r.IsDBNull(5) ? "-" : r.GetString(5), r.GetString(6)), parameters: [new SqlParameter("@student_id", SqlDbType.Int) { Value = id }], cancellationToken: cancellationToken);
        Participations = await database.QueryAsync("SELECT part_id, opportunity, participation_type, start_date, end_date, current_status FROM dbo.ViewMyParticipations(@student_id)", r => new ParticipationRow(r.GetInt32(0), r.GetString(1), r.GetString(2), r.GetDateTime(3), r.GetDateTime(4), r.GetString(5)), parameters: [new SqlParameter("@student_id", SqlDbType.Int) { Value = id }], cancellationToken: cancellationToken);
    }
    public sealed record InterviewRow(int Id, string Opportunity, DateTime Date, TimeSpan Time, string Mode, string Outcome, string Timing);
    public sealed record ParticipationRow(int Id, string Opportunity, string Type, DateTime StartDate, DateTime EndDate, string Status);
}
