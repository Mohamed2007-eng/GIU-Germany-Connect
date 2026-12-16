using System.ComponentModel.DataAnnotations;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using System.Data;

namespace GIUGermanyConnect.Pages.Account;

public class RegisterModel(AccountService accounts, SqlDataService database, ProfilePictureStorageService pictureStorage) : PageModel
{
    public List<StudentProgramOption> Programs { get; private set; } = [];

    [BindProperty]
    public RegistrationInput Input { get; set; } = new();

    public async Task OnGetAsync(CancellationToken cancellationToken) => await LoadProgramsAsync(cancellationToken);

    public async Task<IActionResult> OnPostAsync(CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return Page();
        string? picturePath = null;
        try
        {
            picturePath = await pictureStorage.SaveAsync(Input.ProfilePicture, cancellationToken);
            var parameters = new[]
            {
                new SqlParameter("@full_name", SqlDbType.VarChar, 150) { Value = Input.FullName },
                new SqlParameter("@email", SqlDbType.VarChar, 150) { Value = Input.Email },
                new SqlParameter("@phone", SqlDbType.VarChar, 30) { Value = Input.Phone ?? (object)DBNull.Value },
                new SqlParameter("@student_no", SqlDbType.VarChar, 20) { Value = Input.StudentNumber },
                new SqlParameter("@current_semester", SqlDbType.Int) { Value = Input.CurrentSemester },
                new SqlParameter("@gpa", SqlDbType.Decimal) { Precision = 3, Scale = 2, Value = Input.Gpa },
                new SqlParameter("@language_level", SqlDbType.VarChar, 30) { Value = Input.LanguageLevel },
                new SqlParameter("@cv", SqlDbType.VarChar, 300) { Value = Input.Cv ?? (object)DBNull.Value },
                new SqlParameter("@program_id", SqlDbType.Int) { Value = Input.ProgramId }
            };
            var personId = await accounts.CreateManagedAccountAsync("Student", Input.Password, parameters, cancellationToken);
            if (picturePath is not null)
            {
                try
                {
                    await database.ExecuteAsync("UpdateProfilePicture", CommandType.StoredProcedure, [
                    new SqlParameter("@person_id", SqlDbType.Int) { Value = personId },
                    new SqlParameter("@profile_picture_path", SqlDbType.VarChar, 300) { Value = picturePath }
                    ], cancellationToken);
                }
                catch
                {
                    pictureStorage.Delete(picturePath);
                    throw;
                }
            }
            TempData["Success"] = "Student account registered successfully. You can now log in.";
            return RedirectToPage("Login");
        }
        catch (Exception exception) when (exception is DatabaseOperationException or InvalidOperationException or InvalidProfilePictureException)
        {
            pictureStorage.Delete(picturePath);
            ModelState.AddModelError(string.Empty, exception.Message);
            await LoadProgramsAsync(cancellationToken);
            return Page();
        }
    }

    private async Task LoadProgramsAsync(CancellationToken cancellationToken)
    {
        Programs = await database.QueryAsync("SELECT program_id, name FROM Program ORDER BY name", reader => new StudentProgramOption(reader.GetInt32(0), reader.GetString(1)), cancellationToken: cancellationToken);
    }

    public sealed record StudentProgramOption(int Id, string Name);

    public sealed class RegistrationInput
    {
        [Required, StringLength(150)] public string FullName { get; set; } = string.Empty;
        [Required, EmailAddress, StringLength(150)] public string Email { get; set; } = string.Empty;
        [StringLength(30)] public string Phone { get; set; } = string.Empty;
        [Required, DataType(DataType.Password), MinLength(8)] public string Password { get; set; } = string.Empty;
        [Required, DataType(DataType.Password), Compare(nameof(Password))] public string ConfirmPassword { get; set; } = string.Empty;
        [Required, StringLength(20)] public string StudentNumber { get; set; } = string.Empty;
        [Range(1, 20)] public int CurrentSemester { get; set; }
        [Range(typeof(decimal), "0", "4.00")] public decimal Gpa { get; set; }
        [Required, StringLength(30)] public string LanguageLevel { get; set; } = string.Empty;
        [StringLength(300)] public string? Cv { get; set; }
        [Range(1, int.MaxValue)] public int ProgramId { get; set; }
        public IFormFile? ProfilePicture { get; set; }
    }
}
