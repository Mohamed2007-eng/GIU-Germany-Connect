using System.Data;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;
using System.Security.Claims;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;

namespace GIUGermanyConnect.Pages.Account;

[Authorize]
public class ProfileModel(SqlDataService database, ProfilePictureStorageService pictureStorage) : PageModel
{
    public ProfileRow? Profile { get; private set; }
    public bool PictureSchemaAvailable { get; private set; } = true;

    [BindProperty]
    public IFormFile? ProfilePicture { get; set; }

    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        var personId = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
        try
        {
            var rows = await database.QueryAsync("SELECT person_id, full_name, email, phone, account_status, profile_picture_path FROM Person WHERE person_id = @person_id", reader => new ProfileRow(
                reader.GetInt32(reader.GetOrdinal("person_id")), reader.GetString(reader.GetOrdinal("full_name")), reader.IsDBNull(reader.GetOrdinal("email")) ? string.Empty : reader.GetString(reader.GetOrdinal("email")), reader.IsDBNull(reader.GetOrdinal("phone")) ? string.Empty : reader.GetString(reader.GetOrdinal("phone")), reader.GetString(reader.GetOrdinal("account_status")), reader.IsDBNull(reader.GetOrdinal("profile_picture_path")) ? null : reader.GetString(reader.GetOrdinal("profile_picture_path"))), parameters: [new SqlParameter("@person_id", SqlDbType.Int) { Value = personId }], cancellationToken: cancellationToken);
            Profile = rows.SingleOrDefault();
            await SyncProfilePictureClaimAsync(Profile?.ProfilePicturePath);
        }
        catch (DatabaseOperationException exception) when (IsMissingPictureColumn(exception))
        {
            PictureSchemaAvailable = false;
            var rows = await database.QueryAsync("SELECT person_id, full_name, email, phone, account_status FROM Person WHERE person_id = @person_id", reader => new ProfileRow(
                reader.GetInt32(reader.GetOrdinal("person_id")), reader.GetString(reader.GetOrdinal("full_name")), reader.IsDBNull(reader.GetOrdinal("email")) ? string.Empty : reader.GetString(reader.GetOrdinal("email")), reader.IsDBNull(reader.GetOrdinal("phone")) ? string.Empty : reader.GetString(reader.GetOrdinal("phone")), reader.GetString(reader.GetOrdinal("account_status")), null), parameters: [new SqlParameter("@person_id", SqlDbType.Int) { Value = personId }], cancellationToken: cancellationToken);
            Profile = rows.SingleOrDefault();
            await SyncProfilePictureClaimAsync(null);
        }
    }

    public async Task<IActionResult> OnPostPictureAsync(CancellationToken cancellationToken)
    {
        if (ProfilePicture is null)
        {
            TempData["Error"] = "Choose an image before uploading.";
            return RedirectToPage();
        }

        var personId = int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);
        string? publicPath = null;

        try
        {
            publicPath = await pictureStorage.SaveAsync(ProfilePicture, cancellationToken);
            var oldPath = await GetPicturePathAsync(personId, cancellationToken);
            await database.ExecuteAsync("UpdateProfilePicture", CommandType.StoredProcedure, [
                new SqlParameter("@person_id", SqlDbType.Int) { Value = personId },
                new SqlParameter("@profile_picture_path", SqlDbType.VarChar, 300) { Value = publicPath }
            ], cancellationToken);
            pictureStorage.Delete(oldPath);
            await SyncProfilePictureClaimAsync(publicPath);
            TempData["Success"] = "Profile picture updated successfully.";
        }
        catch (InvalidProfilePictureException exception)
        {
            TempData["Error"] = exception.Message;
        }
        catch (DatabaseOperationException exception)
        {
            pictureStorage.Delete(publicPath);
            TempData["Error"] = exception.Message;
        }
        return RedirectToPage();
    }

    private async Task<string?> GetPicturePathAsync(int personId, CancellationToken cancellationToken)
    {
        var paths = await database.QueryAsync("SELECT profile_picture_path FROM Person WHERE person_id = @person_id", reader => reader.IsDBNull(0) ? null : reader.GetString(0), parameters: [new SqlParameter("@person_id", SqlDbType.Int) { Value = personId }], cancellationToken: cancellationToken);
        return paths.SingleOrDefault();
    }

    private async Task SyncProfilePictureClaimAsync(string? picturePath)
    {
        var identity = new ClaimsIdentity((ClaimsIdentity)User.Identity!);
        foreach (var claim in identity.FindAll("ProfilePicturePath").ToArray())
        {
            identity.RemoveClaim(claim);
        }
        if (!string.IsNullOrWhiteSpace(picturePath))
        {
            identity.AddClaim(new Claim("ProfilePicturePath", picturePath));
        }
        var principal = new ClaimsPrincipal(identity);
        HttpContext.User = principal;
        await HttpContext.SignInAsync(CookieAuthenticationDefaults.AuthenticationScheme, principal);
    }

    private static bool IsMissingPictureColumn(DatabaseOperationException exception) =>
        exception.InnerException is SqlException { Number: 207 } sqlException &&
        sqlException.Message.Contains("profile_picture_path", StringComparison.OrdinalIgnoreCase);

    public sealed record ProfileRow(int PersonId, string FullName, string Email, string Phone, string AccountStatus, string? ProfilePicturePath);
}
