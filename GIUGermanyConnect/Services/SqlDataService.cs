using Microsoft.Data.SqlClient;
using System.Data;

namespace GIUGermanyConnect.Services;

public sealed class SqlDataService(IConfiguration configuration)
{
    private readonly string _connectionString = configuration.GetConnectionString("DefaultConnection")
        ?? throw new InvalidOperationException("ConnectionStrings:DefaultConnection is not configured.");

    public async Task<List<T>> QueryAsync<T>(string sql, Func<SqlDataReader, T> map, CommandType commandType = CommandType.Text, IEnumerable<SqlParameter>? parameters = null, CancellationToken cancellationToken = default)
    {
        try
        {
            await using var connection = new SqlConnection(_connectionString);
            await using var command = new SqlCommand(sql, connection) { CommandType = commandType };
            AddParameters(command, parameters);
            await connection.OpenAsync(cancellationToken);
            await using var reader = await command.ExecuteReaderAsync(cancellationToken);
            var results = new List<T>();
            while (await reader.ReadAsync(cancellationToken))
            {
                results.Add(map(reader));
            }
            return results;
        }
        catch (SqlException exception)
        {
            throw new DatabaseOperationException(GetUserMessage(exception, "The database operation could not be completed. Verify the database is running and the requested data is valid."), exception);
        }
    }

    // Loads (id, name) rows for a dropdown. The query must return the id first and the name second.
    public Task<List<LookupOption>> QueryOptionsAsync(string sql, IEnumerable<SqlParameter>? parameters = null, CancellationToken cancellationToken = default) =>
        QueryAsync(sql, reader => new LookupOption(reader.GetInt32(0), reader.IsDBNull(1) ? $"#{reader.GetInt32(0)}" : reader.GetString(1)), parameters: parameters, cancellationToken: cancellationToken);

    public async Task<int> ExecuteAsync(string sql, CommandType commandType = CommandType.Text, IEnumerable<SqlParameter>? parameters = null, CancellationToken cancellationToken = default)
    {
        try
        {
            await using var connection = new SqlConnection(_connectionString);
            await using var command = new SqlCommand(sql, connection) { CommandType = commandType };
            AddParameters(command, parameters);
            await connection.OpenAsync(cancellationToken);
            return await command.ExecuteNonQueryAsync(cancellationToken);
        }
        catch (SqlException exception)
        {
            throw new DatabaseOperationException(GetUserMessage(exception, "The database operation could not be completed. Verify the database is running and the requested data is valid."), exception);
        }
    }

    public async Task<int> CreateAccountFromProcedureAsync(string createProcedure, string personIdColumn, IEnumerable<SqlParameter> createParameters, string roleName, string passwordHash, string? followUpProcedure = null, bool onlyIfNoSystemAdmin = false, CancellationToken cancellationToken = default)
    {
        var allowedProcedures = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
        {
            "CreatePerson", "AddStudent", "AddGIUAcademic", "AddPartnerProfessor", "AddCompanyRep"
        };
        if (!allowedProcedures.Contains(createProcedure) || (followUpProcedure is not null && followUpProcedure != "RegisterTopicProvider"))
        {
            throw new InvalidOperationException("Unsupported account provisioning operation.");
        }

        try
        {
            await using var connection = new SqlConnection(_connectionString);
            await connection.OpenAsync(cancellationToken);
            await using var transaction = (SqlTransaction)await connection.BeginTransactionAsync(cancellationToken);

            try
            {
                if (onlyIfNoSystemAdmin)
                {
                    await using var guardCommand = new SqlCommand("SELECT COUNT(*) FROM User_Account WITH (UPDLOCK, HOLDLOCK) WHERE role_name = 'System Admin'", connection, transaction);
                    if ((int)await guardCommand.ExecuteScalarAsync(cancellationToken)! > 0)
                    {
                        throw new InvalidOperationException("Initial administrator setup has already been completed.");
                    }
                }

                int personId;
                await using (var command = new SqlCommand(createProcedure, connection, transaction) { CommandType = CommandType.StoredProcedure })
                {
                    AddParameters(command, createParameters);
                    await using var reader = await command.ExecuteReaderAsync(cancellationToken);
                    if (!await reader.ReadAsync(cancellationToken))
                    {
                        throw new InvalidOperationException("The account creation procedure did not return a person ID.");
                    }
                    personId = reader.GetInt32(reader.GetOrdinal(personIdColumn));
                }

                if (followUpProcedure is not null)
                {
                    await using var followUpCommand = new SqlCommand(followUpProcedure, connection, transaction) { CommandType = CommandType.StoredProcedure };
                    followUpCommand.Parameters.Add(new SqlParameter("@person_id", SqlDbType.Int) { Value = personId });
                    await followUpCommand.ExecuteNonQueryAsync(cancellationToken);
                }

                await using (var accountCommand = new SqlCommand("RegisterUserAccount", connection, transaction) { CommandType = CommandType.StoredProcedure })
                {
                    accountCommand.Parameters.Add(new SqlParameter("@person_id", SqlDbType.Int) { Value = personId });
                    accountCommand.Parameters.Add(new SqlParameter("@password_hash", SqlDbType.VarChar, 500) { Value = passwordHash });
                    accountCommand.Parameters.Add(new SqlParameter("@role_name", SqlDbType.VarChar, 50) { Value = roleName });
                    await accountCommand.ExecuteNonQueryAsync(cancellationToken);
                }

                await transaction.CommitAsync(cancellationToken);
                return personId;
            }
            catch
            {
                await transaction.RollbackAsync(cancellationToken);
                throw;
            }
        }
        catch (SqlException exception)
        {
            throw new DatabaseOperationException(GetUserMessage(exception, "The account could not be created. Verify the submitted details and try again."), exception);
        }
    }

    // Errors numbered 50000 and above are raised by our own procedures (THROW), so their messages are safe to show.
    private static string GetUserMessage(SqlException exception, string fallback) =>
        exception.Number >= 50000 ? exception.Message : fallback;

    private static void AddParameters(SqlCommand command, IEnumerable<SqlParameter>? parameters)
    {
        if (parameters is not null)
        {
            command.Parameters.AddRange(parameters.ToArray());
        }
    }
}

public sealed record LookupOption(int Id, string Name);

public sealed class DatabaseOperationException(string message, Exception innerException) : Exception(message, innerException);
