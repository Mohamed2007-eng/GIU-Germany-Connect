using System.Data;
using System.Security.Claims;
using GIUGermanyConnect.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.Data.SqlClient;

namespace GIUGermanyConnect.Pages.Notifications;

[Authorize]
public class NotificationsIndexModel(SqlDataService database) : PageModel
{
    public List<NotificationRow> Items { get; private set; } = [];
    public List<LookupOption> Recipients { get; private set; } = [];
    private int PersonId => int.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    public async Task OnGetAsync(CancellationToken cancellationToken)
    {
        Items = await database.QueryAsync(
            "SELECT notif_id, message, [timestamp], category, urgency, read_status FROM dbo.ViewMyNotifications(@recipient_id, 0)",
            reader => new NotificationRow(reader.GetInt32(0), reader.GetString(1), reader.GetDateTime(2), reader.GetString(3), reader.GetString(4), reader.GetBoolean(5)),
            parameters: [new SqlParameter("@recipient_id", SqlDbType.Int) { Value = PersonId }],
            cancellationToken: cancellationToken);
        if (User.IsInRole("System Admin"))
        {
            Recipients = await database.QueryOptionsAsync("SELECT person_id, CONCAT(full_name, ' (', email, ')') FROM Person ORDER BY full_name", cancellationToken: cancellationToken);
        }
    }

    public Task<IActionResult> OnPostSendAsync(int recipientId, string message, string category, string urgency, CancellationToken cancellationToken) => ExecuteAsync(
        "SendNotification",
        [I("@recipient_id", recipientId), P("@message", message), P("@category", category), P("@urgency", urgency)],
        "Notification sent successfully.", cancellationToken);

    public Task<IActionResult> OnPostReadAsync(int notificationId, CancellationToken cancellationToken) => ExecuteAsync(
        "MarkNotificationRead",
        [I("@notif_id", notificationId), I("@recipient_id", PersonId)],
        "Notification marked as read.", cancellationToken);

    public Task<IActionResult> OnPostReadAllAsync(CancellationToken cancellationToken) => ExecuteAsync(
        "MarkAllNotificationsRead",
        [I("@recipient_id", PersonId)],
        "All notifications marked as read.", cancellationToken);

    private async Task<IActionResult> ExecuteAsync(string procedure, IEnumerable<SqlParameter> parameters, string success, CancellationToken cancellationToken)
    {
        try
        {
            await database.ExecuteAsync(procedure, CommandType.StoredProcedure, parameters, cancellationToken);
            TempData["Success"] = success;
        }
        catch (DatabaseOperationException exception)
        {
            TempData["Error"] = exception.Message;
        }
        return RedirectToPage();
    }

    private static SqlParameter P(string name, string value) => new(name, SqlDbType.VarChar, 500) { Value = value };
    private static SqlParameter I(string name, int value) => new(name, SqlDbType.Int) { Value = value };
    public sealed record NotificationRow(int Id, string Message, DateTime Timestamp, string Category, string Urgency, bool IsRead);
}
