using System.Data;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;

namespace GIUGermanyConnect.Pages.Academic;

[Authorize(Roles = "System Admin")]
public class AcademicIndexModel(SqlDataService database) : PageModel
{
    public List<LookupOption> Faculties { get; private set; } = [];
    public List<LookupOption> Departments { get; private set; } = [];
    public List<LookupOption> Programs { get; private set; } = [];

    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        Faculties = await database.QueryOptionsAsync("SELECT faculty_id, name FROM Faculty ORDER BY name", cancellationToken: cancellationToken);
        Departments = await database.QueryOptionsAsync("SELECT dept_id, name FROM Department ORDER BY name", cancellationToken: cancellationToken);
        Programs = await database.QueryOptionsAsync("SELECT program_id, name FROM Program ORDER BY name", cancellationToken: cancellationToken);
    }

    public async Task<IActionResult> OnPostAsync(string action, string name, string? description, int facultyId, string degreeLevel, int totalCreditHours, int departmentId, string code, string title, int creditHours, int level, int programId, string country, string city, string partnershipStatus, string? contactInfo, CancellationToken cancellationToken)
    {
        try
        {
            IEnumerable<SqlParameter> parameters = action switch
            {
                "faculty" => new[] { P("@name", name), P("@description", description) },
                "department" => new[] { P("@name", name), P("@description", description), I("@faculty_id", facultyId) },
                "program" => new[] { P("@name", name), P("@degree_level", degreeLevel), I("@total_credit_hours", totalCreditHours), P("@description", description), I("@dept_id", departmentId) },
                "course" => new[] { P("@code", code), P("@title", title), I("@credit_hours", creditHours), I("@level", level), I("@program_id", programId) },
                "university" => new[] { P("@name", name), P("@country", country), P("@city", city), P("@description", description), P("@partnership_status", partnershipStatus), P("@contact_info", contactInfo) },
                _ => throw new InvalidOperationException("Unknown catalogue action.")
            };
            var procedure = action switch { "faculty" => "AddFaculty", "department" => "AddDepartment", "program" => "AddProgram", "course" => "AddCourse", _ => "AddPartnerUniversity" };
            await database.ExecuteAsync(procedure, CommandType.StoredProcedure, parameters, cancellationToken);
            TempData["Success"] = "The catalogue item was added successfully.";
        }
        catch (Exception exception) when (exception is DatabaseOperationException or InvalidOperationException) { TempData["Error"] = exception.Message; }
        return RedirectToPage();
    }

    private static SqlParameter P(string name, string? value) => new(name, SqlDbType.VarChar, 500) { Value = value ?? (object)DBNull.Value };
    private static SqlParameter I(string name, int value) => new(name, SqlDbType.Int) { Value = value };
}
