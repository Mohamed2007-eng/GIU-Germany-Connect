using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.Data.SqlClient;
using System.Data;
using System.Security.Claims;
using System.Security.Cryptography;

namespace GIUGermanyConnect.Services;

public sealed class AccountService(SqlDataService database, IHttpContextAccessor httpContextAccessor, IConfiguration configuration)
{
    public async Task SignInAsync(string email, string password, CancellationToken cancellationToken = default)
    {
        var accounts = await database.QueryAsync(
            "GetUserAccount",
            reader => new AccountRecord(
                reader.GetInt32(reader.GetOrdinal("person_id")),
                reader.GetString(reader.GetOrdinal("password_hash")),
                reader.GetString(reader.GetOrdinal("role_name")),
                reader.GetBoolean(reader.GetOrdinal("is_active")),
                reader.GetString(reader.GetOrdinal("full_name")),
                reader.GetString(reader.GetOrdinal("email")),
                reader.GetString(reader.GetOrdinal("account_status")),
                GetOptionalString(reader, "profile_picture_path")),
            CommandType.StoredProcedure,
            [new SqlParameter("@email", SqlDbType.VarChar, 150) { Value = email }],
            cancellationToken);

        var account = accounts.SingleOrDefault();
        if (account is null || !account.IsActive || account.AccountStatus != "Active" || !VerifyPassword(password, account.PasswordHash))
        {
            throw new InvalidOperationException("The email or password is incorrect, or the account is inactive.");
        }

        var claims = new List<Claim>
        {
            new Claim(ClaimTypes.NameIdentifier, account.PersonId.ToString()),
            new Claim(ClaimTypes.Name, account.FullName),
            new Claim(ClaimTypes.Email, account.Email),
            new Claim(ClaimTypes.Role, account.RoleName)
        };
        if (!string.IsNullOrWhiteSpace(account.ProfilePicturePath))
        {
            claims.Add(new Claim("ProfilePicturePath", account.ProfilePicturePath));
        }
        var identity = new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme);
        await httpContextAccessor.HttpContext!.SignInAsync(CookieAuthenticationDefaults.AuthenticationScheme, new ClaimsPrincipal(identity));
    }

    public async Task<bool> IsAccountActiveAsync(int personId, CancellationToken cancellationToken = default)
    {
        var active = await database.QueryAsync(
            "SELECT p.person_id FROM User_Account ua INNER JOIN Person p ON p.person_id = ua.person_id WHERE ua.person_id = @person_id AND ua.is_active = 1 AND p.account_status = 'Active'",
            reader => reader.GetInt32(0),
            parameters: [new SqlParameter("@person_id", SqlDbType.Int) { Value = personId }],
            cancellationToken: cancellationToken);
        return active.Count > 0;
    }

    private static string? GetOptionalString(SqlDataReader reader, string columnName)
    {
        int ordinal;
        try
        {
            ordinal = reader.GetOrdinal(columnName);
        }
        catch (IndexOutOfRangeException)
        {
            return null;
        }
        return reader.IsDBNull(ordinal) ? null : reader.GetString(ordinal);
    }

    public async Task SignOutAsync() => await httpContextAccessor.HttpContext!.SignOutAsync(CookieAuthenticationDefaults.AuthenticationScheme);

    public async Task RegisterAsync(int personId, string password, string roleName, CancellationToken cancellationToken = default)
    {
        var hash = HashPassword(password);
        await database.ExecuteAsync(
            "RegisterUserAccount",
            CommandType.StoredProcedure,
            [
                new SqlParameter("@person_id", SqlDbType.Int) { Value = personId },
                new SqlParameter("@password_hash", SqlDbType.VarChar, 500) { Value = hash },
                new SqlParameter("@role_name", SqlDbType.VarChar, 50) { Value = roleName }
            ],
            cancellationToken);
    }

    public async Task<int> CreatePersonAndRegisterAsync(string fullName, string email, string phone, string password, string roleName, CancellationToken cancellationToken = default)
    {
        var people = await database.QueryAsync(
            "CreatePerson",
            reader => reader.GetInt32(reader.GetOrdinal("PersonID")),
            CommandType.StoredProcedure,
            [
                new SqlParameter("@full_name", SqlDbType.VarChar, 150) { Value = fullName },
                new SqlParameter("@email", SqlDbType.VarChar, 150) { Value = email },
                new SqlParameter("@phone", SqlDbType.VarChar, 30) { Value = phone }
            ],
            cancellationToken);

        var personId = people.Single();
        await RegisterAsync(personId, password, roleName, cancellationToken);
        return personId;
    }

    public async Task<bool> SystemAdminExistsAsync(CancellationToken cancellationToken = default)
    {
        var counts = await database.QueryAsync("SELECT COUNT(*) FROM User_Account WHERE role_name = 'System Admin'", reader => reader.GetInt32(0), cancellationToken: cancellationToken);
        return counts.Single() > 0;
    }

    // First-time setup is open only while it is enabled in configuration and no System Admin exists.
    public async Task<bool> IsInitialSetupAvailableAsync(CancellationToken cancellationToken = default) =>
        configuration.GetValue<bool>("AdminBootstrap:Enabled") && !await SystemAdminExistsAsync(cancellationToken);

    public Task<int> CreateInitialAdminAsync(string fullName, string email, string phone, string password, CancellationToken cancellationToken = default) =>
        database.CreateAccountFromProcedureAsync("CreatePerson", "PersonID", [
            new SqlParameter("@full_name", SqlDbType.VarChar, 150) { Value = fullName },
            new SqlParameter("@email", SqlDbType.VarChar, 150) { Value = email },
            new SqlParameter("@phone", SqlDbType.VarChar, 30) { Value = phone }
        ], "System Admin", HashPassword(password), onlyIfNoSystemAdmin: true, cancellationToken: cancellationToken);

    public Task<int> CreateManagedAccountAsync(string roleName, string password, IEnumerable<SqlParameter> profileParameters, CancellationToken cancellationToken = default, string? topicProviderType = null)
    {
        // A Topic Provider is an academic, professor or company representative who is also registered as a provider.
        var isTopicProvider = roleName == "Topic Provider";
        var (procedure, resultColumn) = (isTopicProvider ? topicProviderType : roleName) switch
        {
            "System Admin" => ("CreatePerson", "PersonID"),
            "Student" => ("AddStudent", "NewPersonID"),
            "GIU Academic" or "Cooperation Coordinator" or "Program Coordinator" => ("AddGIUAcademic", "NewPersonID"),
            "Partner Professor" => ("AddPartnerProfessor", "NewPersonID"),
            "Company Representative" => ("AddCompanyRep", "NewPersonID"),
            _ => throw new InvalidOperationException("Unsupported account role.")
        };
        return database.CreateAccountFromProcedureAsync(procedure, resultColumn, profileParameters, roleName, HashPassword(password), isTopicProvider ? "RegisterTopicProvider" : null, cancellationToken: cancellationToken);
    }

    private static string HashPassword(string password)
    {
        var salt = RandomNumberGenerator.GetBytes(16);
        var hash = Rfc2898DeriveBytes.Pbkdf2(password, salt, 100_000, HashAlgorithmName.SHA256, 32);
        return $"100000.{Convert.ToBase64String(salt)}.{Convert.ToBase64String(hash)}";
    }

    private static bool VerifyPassword(string password, string encoded)
    {
        var parts = encoded.Split('.', 3);
        if (parts.Length != 3 || !int.TryParse(parts[0], out var iterations)) return false;
        var salt = Convert.FromBase64String(parts[1]);
        var expected = Convert.FromBase64String(parts[2]);
        var actual = Rfc2898DeriveBytes.Pbkdf2(password, salt, iterations, HashAlgorithmName.SHA256, expected.Length);
        return CryptographicOperations.FixedTimeEquals(actual, expected);
    }

    private sealed record AccountRecord(int PersonId, string PasswordHash, string RoleName, bool IsActive, string FullName, string Email, string AccountStatus, string? ProfilePicturePath);
}
