using System.ComponentModel.DataAnnotations;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace GIUGermanyConnect.Pages.Account;

public class LoginModel(AccountService accounts) : PageModel
{
    [BindProperty]
    public LoginInput Input { get; set; } = new();

    public bool SetupAvailable { get; private set; }

    public async Task OnGetAsync(string? returnUrl = null, CancellationToken cancellationToken = default)
    {
        Input.ReturnUrl = returnUrl;
        try { SetupAvailable = await accounts.IsInitialSetupAvailableAsync(cancellationToken); }
        catch (DatabaseOperationException) { SetupAvailable = false; } // Still show the login form if the database is down.
    }

    public async Task<IActionResult> OnPostAsync(CancellationToken cancellationToken)
    {
        if (!ModelState.IsValid) return Page();
        try
        {
            await accounts.SignInAsync(Input.Email, Input.Password, cancellationToken);
            return LocalRedirect(string.IsNullOrWhiteSpace(Input.ReturnUrl) ? "/" : Input.ReturnUrl);
        }
        catch (Exception exception) when (exception is DatabaseOperationException or InvalidOperationException)
        {
            ModelState.AddModelError(string.Empty, exception.Message);
            return Page();
        }
    }

    public sealed class LoginInput
    {
        [Required, EmailAddress] public string Email { get; set; } = string.Empty;
        [Required, DataType(DataType.Password)] public string Password { get; set; } = string.Empty;
        public string? ReturnUrl { get; set; }
    }
}
