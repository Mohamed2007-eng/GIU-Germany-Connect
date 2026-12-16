using System.Data;
using System.Security.Claims;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;

namespace GIUGermanyConnect.Pages.Student;

[Authorize(Roles = "Student")]
public class StudentProfileModel(SqlDataService database) : PageModel
{
    [BindProperty] public ProfileInput Input { get; set; } = new();
    public List<string> CompletedCourses { get; private set; } = [];
    public List<string> Skills { get; private set; } = [];
    public List<LookupOption> CourseOptions { get; private set; } = [];
    public List<LookupOption> SkillOptions { get; private set; } = [];
    public AcademicProfile? AcademicDetails { get; private set; }
    private int StudentId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    public async Task OnGetAsync(CancellationToken cancellationToken) => await LoadAsync(cancellationToken);

    public async Task<IActionResult> OnPostUpdateAsync(CancellationToken cancellationToken) => await ExecuteAsync("UpdateStudentProfile", [
        new SqlParameter("@person_id", SqlDbType.Int) { Value = StudentId }, new SqlParameter("@current_semester", SqlDbType.Int) { Value = Input.CurrentSemester }, new SqlParameter("@language_level", SqlDbType.VarChar, 30) { Value = Input.LanguageLevel ?? (object)DBNull.Value }, new SqlParameter("@cv", SqlDbType.VarChar, 300) { Value = Input.Cv ?? (object)DBNull.Value }
    ], "Profile updated successfully.", cancellationToken);

    public async Task<IActionResult> OnPostCourseAsync(int courseId, CancellationToken cancellationToken) => await ExecuteAsync("AddCompletedCourse", [
        new SqlParameter("@student_id", SqlDbType.Int) { Value = StudentId }, new SqlParameter("@course_id", SqlDbType.Int) { Value = courseId }
    ], "Completed course recorded successfully.", cancellationToken);

    public async Task<IActionResult> OnPostSkillAsync(int skillId, CancellationToken cancellationToken) => await ExecuteAsync("AddMySkill", [
        new SqlParameter("@student_id", SqlDbType.Int) { Value = StudentId }, new SqlParameter("@skill_id", SqlDbType.Int) { Value = skillId }
    ], "Skill recorded successfully.", cancellationToken);

    public async Task<IActionResult> OnPostInterestAsync(string interest, CancellationToken cancellationToken) => await ExecuteAsync("AddInterest", [
        new SqlParameter("@person_id", SqlDbType.Int) { Value = StudentId }, new SqlParameter("@interest", SqlDbType.VarChar, 100) { Value = interest }
    ], "Interest added successfully.", cancellationToken);

    private async Task<IActionResult> ExecuteAsync(string procedure, IEnumerable<SqlParameter> parameters, string success, CancellationToken cancellationToken)
    {
        try { await database.ExecuteAsync(procedure, CommandType.StoredProcedure, parameters, cancellationToken); TempData["Success"] = success; }
        catch (DatabaseOperationException exception) { TempData["Error"] = exception.Message; }
        return RedirectToPage();
    }

    private async Task LoadAsync(CancellationToken cancellationToken)
    {
        var academicDetails = await database.QueryAsync("SELECT student_no, current_semester, gpa, language_level, cv, program, department, faculty FROM dbo.ViewMyProfile(@student_id)", r => new AcademicProfile(
            OptionalString(r, "student_no"), OptionalInt(r, "current_semester"), OptionalDecimal(r, "gpa"), OptionalString(r, "language_level"),
            OptionalString(r, "cv"), OptionalString(r, "program"), OptionalString(r, "department"), OptionalString(r, "faculty")),
            parameters: [new SqlParameter("@student_id", SqlDbType.Int) { Value = StudentId }], cancellationToken: cancellationToken);
        var courses = await database.QueryAsync("SELECT c.code + ' - ' + c.title FROM Completed_Course cc INNER JOIN Course c ON c.course_id = cc.course_id WHERE cc.student_id = @student_id", r => r.GetString(0), parameters: [new SqlParameter("@student_id", SqlDbType.Int) { Value = StudentId }], cancellationToken: cancellationToken);
        var skills = await database.QueryAsync("SELECT sk.name FROM Student_Skill ss INNER JOIN Skill sk ON sk.skill_id = ss.skill_id WHERE ss.student_id = @student_id", r => r.GetString(0), parameters: [new SqlParameter("@student_id", SqlDbType.Int) { Value = StudentId }], cancellationToken: cancellationToken);
        AcademicDetails = academicDetails.SingleOrDefault();
        if (AcademicDetails is not null)
        {
            Input.CurrentSemester = AcademicDetails.CurrentSemester ?? 0;
            Input.LanguageLevel = AcademicDetails.LanguageLevel;
            Input.Cv = AcademicDetails.Cv;
        }
        CompletedCourses = courses; Skills = skills;
        CourseOptions = await database.QueryOptionsAsync("SELECT c.course_id, CONCAT(c.code, ' - ', c.title) FROM Course c WHERE NOT EXISTS (SELECT 1 FROM Completed_Course cc WHERE cc.course_id = c.course_id AND cc.student_id = @student_id) ORDER BY c.code", [new SqlParameter("@student_id", SqlDbType.Int) { Value = StudentId }], cancellationToken);
        SkillOptions = await database.QueryOptionsAsync("SELECT sk.skill_id, sk.name FROM Skill sk WHERE NOT EXISTS (SELECT 1 FROM Student_Skill ss WHERE ss.skill_id = sk.skill_id AND ss.student_id = @student_id) ORDER BY sk.name", [new SqlParameter("@student_id", SqlDbType.Int) { Value = StudentId }], cancellationToken);
    }

    private static string? OptionalString(SqlDataReader reader, string column) { var index = reader.GetOrdinal(column); return reader.IsDBNull(index) ? null : reader.GetString(index); }
    private static int? OptionalInt(SqlDataReader reader, string column) { var index = reader.GetOrdinal(column); return reader.IsDBNull(index) ? null : reader.GetInt32(index); }
    private static decimal? OptionalDecimal(SqlDataReader reader, string column) { var index = reader.GetOrdinal(column); return reader.IsDBNull(index) ? null : reader.GetDecimal(index); }

    public sealed class ProfileInput { public int CurrentSemester { get; set; } public string? LanguageLevel { get; set; } public string? Cv { get; set; } }
    public sealed record AcademicProfile(string? StudentNumber, int? CurrentSemester, decimal? Gpa, string? LanguageLevel, string? Cv, string? Program, string? Department, string? Faculty);
}
