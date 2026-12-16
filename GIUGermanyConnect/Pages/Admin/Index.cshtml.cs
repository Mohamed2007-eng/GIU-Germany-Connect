using System.Data;
using System.Net.Mail;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;

namespace GIUGermanyConnect.Pages.Admin;

public class AdminIndexModel(SqlDataService database, AccountService accounts) : PageModel
{
    public IReadOnlyList<PersonRow> People { get; private set; } = [];
    public List<LookupOption> Programs { get; private set; } = [];
    public List<LookupOption> Departments { get; private set; } = [];
    public List<LookupOption> PartnerDepartments { get; private set; } = [];

    [BindProperty(SupportsGet = true)]
    public int? SelectedPersonId { get; set; }
    public PersonDetail? SelectedPerson { get; private set; }

    [BindProperty]
    public AccountInput Input { get; set; } = new();

    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        People = await LoadPeopleAsync(cancellationToken);
        Programs = await database.QueryOptionsAsync("SELECT program_id, name FROM Program ORDER BY name", cancellationToken: cancellationToken);
        Departments = await database.QueryOptionsAsync("SELECT dept_id, name FROM Department ORDER BY name", cancellationToken: cancellationToken);
        PartnerDepartments = await database.QueryOptionsAsync("SELECT pd.pdept_id, CONCAT(pd.name, ' - ', u.name) FROM Partner_Department pd LEFT JOIN University u ON u.uni_id = pd.partner_uni_id ORDER BY u.name, pd.name", cancellationToken: cancellationToken);
        if (SelectedPersonId is int personId)
        {
            var details = await database.QueryAsync("SELECT * FROM dbo.ViewPersonInfo(@person_id)", r => new PersonDetail(
                r.GetInt32(r.GetOrdinal("person_id")), r.GetString(r.GetOrdinal("full_name")),
                NullableString(r, "email"), NullableString(r, "phone"), NullableString(r, "account_status"),
                r.GetString(r.GetOrdinal("person_role")), NullableString(r, "student_no"), NullableInt(r, "current_semester"),
                NullableDecimal(r, "gpa"), NullableString(r, "language_level"), NullableString(r, "cv"),
                NullableInt(r, "program_id"), NullableString(r, "academic_rank"), NullableInt(r, "dept_id"),
                NullableString(r, "professor_title"), NullableInt(r, "pdept_id"), NullableString(r, "company_name"),
                NullableString(r, "sector"), NullableString(r, "position"), NullableString(r, "location"),
                r.GetInt32(r.GetOrdinal("is_topic_provider")) != 0, NullableString(r, "interviewer_role")),
                parameters: [new SqlParameter("@person_id", SqlDbType.Int) { Value = personId }], cancellationToken: cancellationToken);
            SelectedPerson = details.SingleOrDefault();
        }
    }

    public async Task<IActionResult> OnPostStatusAsync(int personId, string status, CancellationToken cancellationToken)
    {
        try
        {
            await database.ExecuteAsync("UpdateAccountStatus", CommandType.StoredProcedure, [
                new SqlParameter("@person_id", SqlDbType.Int) { Value = personId },
                new SqlParameter("@account_status", SqlDbType.VarChar, 20) { Value = status }
            ], cancellationToken);
            TempData["Success"] = "The account status was updated successfully.";
        }
        catch (DatabaseOperationException exception)
        {
            TempData["Error"] = exception.Message;
        }
        return RedirectToPage();
    }

    public async Task<IActionResult> OnPostCreateAccountAsync(CancellationToken cancellationToken)
    {
        try
        {
            if (string.IsNullOrWhiteSpace(Input.FullName) || string.IsNullOrWhiteSpace(Input.Email) || string.IsNullOrEmpty(Input.Password) || Input.Password.Length < 8)
            {
                throw new InvalidOperationException("Name and email are required, and the initial password must contain at least 8 characters.");
            }
            if (!IsValidEmail(Input.Email))
                throw new InvalidOperationException("Enter a valid email address, for example name@example.com.");
            if (Input.RoleName == "Student" && (Input.ProgramId <= 0 || string.IsNullOrWhiteSpace(Input.StudentNumber)))
                throw new InvalidOperationException("Student number and program are required for a student account.");
            if (Input.RoleName == "Student" && Input.CurrentSemester is not (>= 1 and <= 20))
                throw new InvalidOperationException("Semester must be a whole number between 1 and 20.");
            if (Input.RoleName == "Student" && Input.Gpa is not (>= 0m and <= 4.00m))
                throw new InvalidOperationException("GPA must be a number between 0 and 4.00.");
            var profileType = Input.RoleName == "Topic Provider" ? Input.TopicProviderType : Input.RoleName;
            if (Input.RoleName == "Topic Provider" && profileType is not ("GIU Academic" or "Partner Professor" or "Company Representative"))
                throw new InvalidOperationException("Choose whether the topic provider is a GIU academic, partner professor or company representative.");
            if (profileType is "GIU Academic" or "Cooperation Coordinator" or "Program Coordinator" && Input.DepartmentId <= 0)
                throw new InvalidOperationException("Select a valid department for an academic account.");
            if (profileType == "Partner Professor" && Input.PartnerDepartmentId <= 0)
                throw new InvalidOperationException("Select a valid partner department for a professor account.");

            var parameters = new List<SqlParameter>
            {
                P("@full_name", Input.FullName, 150),
                P("@email", Input.Email, 150),
                P("@phone", Input.Phone, 30)
            };
            string role = Input.RoleName;
            switch (profileType)
            {
                case "System Admin":
                    break;
                case "Student":
                    parameters.AddRange([
                        P("@student_no", Input.StudentNumber, 20), I("@current_semester", Input.CurrentSemester!.Value), Decimal("@gpa", Input.Gpa!.Value),
                        P("@language_level", Input.LanguageLevel, 30), P("@cv", Input.Cv, 300), I("@program_id", Input.ProgramId)
                    ]);
                    break;
                case "GIU Academic":
                case "Cooperation Coordinator":
                case "Program Coordinator":
                    parameters.AddRange([P("@academic_rank", Input.AcademicRank, 50), I("@dept_id", Input.DepartmentId)]);
                    break;
                case "Partner Professor":
                    parameters.AddRange([P("@title", Input.Title, 50), I("@pdept_id", Input.PartnerDepartmentId)]);
                    break;
                case "Company Representative":
                    parameters.AddRange([
                        P("@company_name", Input.CompanyName, 150), P("@sector", Input.Sector, 100),
                        P("@position", Input.Position, 100), P("@location", Input.Location, 100)
                    ]);
                    break;
                default:
                    throw new InvalidOperationException("Select a supported role.");
            }

            await accounts.CreateManagedAccountAsync(role, Input.Password, parameters, cancellationToken, Input.TopicProviderType);
            TempData["Success"] = $"{role} account created successfully.";
        }
        catch (Exception exception) when (exception is DatabaseOperationException or InvalidOperationException)
        {
            TempData["Error"] = exception.Message;
        }
        return RedirectToPage();
    }

    private static bool IsValidEmail(string email) =>
        MailAddress.TryCreate(email, out var address) && address.Address == email && address.Host.Contains('.');

    private static SqlParameter P(string name, string? value, int size) => new(name, SqlDbType.VarChar, size) { Value = value ?? (object)DBNull.Value };
    private static SqlParameter I(string name, int value) => new(name, SqlDbType.Int) { Value = value };
    private static SqlParameter Decimal(string name, decimal value) => new(name, SqlDbType.Decimal) { Precision = 3, Scale = 2, Value = value };
    private static string? NullableString(SqlDataReader reader, string column) { var ordinal = reader.GetOrdinal(column); return reader.IsDBNull(ordinal) ? null : reader.GetString(ordinal); }
    private static int? NullableInt(SqlDataReader reader, string column) { var ordinal = reader.GetOrdinal(column); return reader.IsDBNull(ordinal) ? null : reader.GetInt32(ordinal); }
    private static decimal? NullableDecimal(SqlDataReader reader, string column) { var ordinal = reader.GetOrdinal(column); return reader.IsDBNull(ordinal) ? null : reader.GetDecimal(ordinal); }

    private async Task<IReadOnlyList<PersonRow>> LoadPeopleAsync(CancellationToken cancellationToken)
    {
        return await database.QueryAsync("SELECT p.person_id, p.full_name, p.email, p.account_status, COALESCE(ua.role_name, 'Unregistered') AS role_name FROM Person p LEFT JOIN User_Account ua ON ua.person_id = p.person_id ORDER BY p.full_name", reader => new PersonRow(
            reader.GetInt32(reader.GetOrdinal("person_id")),
            reader.GetString(reader.GetOrdinal("full_name")),
            reader.IsDBNull(reader.GetOrdinal("email")) ? string.Empty : reader.GetString(reader.GetOrdinal("email")),
            reader.GetString(reader.GetOrdinal("account_status")),
            reader.GetString(reader.GetOrdinal("role_name"))), cancellationToken: cancellationToken);
    }

    public sealed record PersonRow(int PersonId, string FullName, string Email, string AccountStatus, string RoleName);
    public sealed record PersonDetail(int PersonId, string FullName, string? Email, string? Phone, string? AccountStatus, string Role, string? StudentNumber, int? CurrentSemester, decimal? Gpa, string? LanguageLevel, string? Cv, int? ProgramId, string? AcademicRank, int? DepartmentId, string? ProfessorTitle, int? PartnerDepartmentId, string? CompanyName, string? Sector, string? Position, string? Location, bool IsTopicProvider, string? InterviewerRole);

    public sealed class AccountInput
    {
        public string RoleName { get; set; } = "Student";
        public string? TopicProviderType { get; set; }
        public string FullName { get; set; } = string.Empty;
        public string Email { get; set; } = string.Empty;
        public string Phone { get; set; } = string.Empty;
        public string Password { get; set; } = string.Empty;
        public string StudentNumber { get; set; } = string.Empty;
        public int? CurrentSemester { get; set; }
        public decimal? Gpa { get; set; }
        public string LanguageLevel { get; set; } = string.Empty;
        public string Cv { get; set; } = string.Empty;
        public int ProgramId { get; set; }
        public string AcademicRank { get; set; } = string.Empty;
        public int DepartmentId { get; set; }
        public string Title { get; set; } = string.Empty;
        public int PartnerDepartmentId { get; set; }
        public string CompanyName { get; set; } = string.Empty;
        public string Sector { get; set; } = string.Empty;
        public string Position { get; set; } = string.Empty;
        public string Location { get; set; } = string.Empty;
    }
}
