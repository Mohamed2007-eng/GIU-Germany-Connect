using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace GIUGermanyConnect.Pages.Account;

public class LogoutModel(AccountService accounts) : PageModel
{
    public async Task<IActionResult> OnPostAsync()
    {
        await accounts.SignOutAsync();
        TempData["Success"] = "You have been logged out.";
        return RedirectToPage("/Index");
    }
}
