using System.ComponentModel.DataAnnotations;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace GIUGermanyConnect.Pages.Account;

public class SetupModel(AccountService accounts) : PageModel
{
    [BindProperty]
    public SetupInput Input { get; set; } = new();

    public async Task<IActionResult> OnGetAsync(CancellationToken cancellationToken) =>
        await accounts.IsInitialSetupAvailableAsync(cancellationToken) ? Page() : NotFound();

    public async Task<IActionResult> OnPostAsync(CancellationToken cancellationToken)
    {
        if (!await accounts.IsInitialSetupAvailableAsync(cancellationToken)) return NotFound();
        if (!ModelState.IsValid) return Page();
        try
        {
            await accounts.CreateInitialAdminAsync(Input.FullName, Input.Email, Input.Phone, Input.Password, cancellationToken);
            TempData["Success"] = "System Admin created successfully. You can now log in.";
            return RedirectToPage("Login");
        }
        catch (Exception exception) when (exception is DatabaseOperationException or InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, exception.Message);
            return Page();
        }
    }

    public sealed class SetupInput
    {
        [Required, StringLength(150)] public string FullName { get; set; } = string.Empty;
        [Required, EmailAddress, StringLength(150)] public string Email { get; set; } = string.Empty;
        [Required, StringLength(30)] public string Phone { get; set; } = string.Empty;
        [Required, DataType(DataType.Password), MinLength(8)] public string Password { get; set; } = string.Empty;
        [Required, DataType(DataType.Password), Compare(nameof(Password))] public string ConfirmPassword { get; set; } = string.Empty;
    }
}
