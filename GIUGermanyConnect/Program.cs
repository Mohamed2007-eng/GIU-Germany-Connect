using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using System.Security.Claims;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddRazorPages(options =>
{
    options.Conventions.AuthorizeFolder("/Admin", "SystemAdmin");
    options.Conventions.AuthorizeFolder("/Cooperation", "CooperationCoordinator");
    options.Conventions.AuthorizeFolder("/Programs", "ProgramCoordinator");
});

builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.LoginPath = "/Account/Login";
        options.AccessDeniedPath = "/Account/AccessDenied";
        options.ExpireTimeSpan = TimeSpan.FromHours(8);
        options.SlidingExpiration = true;
        // Re-check the account on every request so Inactive/Suspended users lose access immediately.
        options.Events.OnValidatePrincipal = async context =>
        {
            var accounts = context.HttpContext.RequestServices.GetRequiredService<GIUGermanyConnect.Services.AccountService>();
            try
            {
                if (int.TryParse(context.Principal?.FindFirst(ClaimTypes.NameIdentifier)?.Value, out var personId)
                    && await accounts.IsAccountActiveAsync(personId, context.HttpContext.RequestAborted))
                {
                    return;
                }
            }
            catch (GIUGermanyConnect.Services.DatabaseOperationException)
            {
                // Status unknown: deny this request but keep the cookie, so the session resumes when the database is back.
                context.RejectPrincipal();
                return;
            }
            context.RejectPrincipal();
            await context.HttpContext.SignOutAsync(CookieAuthenticationDefaults.AuthenticationScheme);
        };
    });

builder.Services.AddAuthorization(options =>
{
    options.AddPolicy("SystemAdmin", policy => policy.RequireRole("System Admin"));
    options.AddPolicy("CooperationCoordinator", policy => policy.RequireRole("Cooperation Coordinator"));
    options.AddPolicy("ProgramCoordinator", policy => policy.RequireRole("Program Coordinator"));
});

builder.Services.AddHttpContextAccessor();
builder.Services.AddSingleton<GIUGermanyConnect.Services.SqlDataService>();
builder.Services.AddScoped<GIUGermanyConnect.Services.AccountService>();
builder.Services.AddSingleton<GIUGermanyConnect.Services.ProfilePictureStorageService>();

var app = builder.Build();

// Configure the HTTP request pipeline.
if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Error");
    app.UseHsts();
}

app.UseHttpsRedirection();
app.UseStaticFiles();
app.UseRouting();
app.UseAuthentication();
app.UseAuthorization();

app.MapRazorPages();


app.Run();
