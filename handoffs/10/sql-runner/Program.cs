using System.Text.RegularExpressions;
using Microsoft.Data.SqlClient;

if (args.Length != 2 || args[0] is not ("--rollback-dev" or "--reversal-dev"))
    throw new InvalidOperationException("Use --rollback-dev or --reversal-dev followed by the staging directory.");
var connectionString = Environment.GetEnvironmentVariable("ConnectionStrings__DefaultConnection")
    ?? throw new InvalidOperationException("Authorized DEV connection required.");
var builder = new SqlConnectionStringBuilder(connectionString);
if (builder.InitialCatalog != "MarVirtualDb_Dev")
    throw new InvalidOperationException("Unexpected catalog.");
await using var connection = new SqlConnection(builder.ConnectionString);
await connection.OpenAsync();
async Task<object?> Scalar(string sql)
{
    using var command = new SqlCommand(sql, connection) { CommandTimeout = 15 };
    return await command.ExecuteScalarAsync();
}
if ((string?)await Scalar("SELECT DB_NAME()") != "MarVirtualDb_Dev")
    throw new InvalidOperationException("Unexpected database.");
if (await Scalar("SELECT OBJECT_ID(N'security.UserCompanyApplications')") is not null and not DBNull)
    throw new InvalidOperationException("Relation already exists; review baseline.");
const string snapshot = """
SELECT STRING_AGG(CONVERT(varchar(max), CONCAT(v.Name, ':',
 COALESCE(CONVERT(varchar(64), HASHBYTES('SHA2_256', OBJECT_DEFINITION(OBJECT_ID(v.Name))), 2), '-'), ':',
 COALESCE(CONVERT(varchar(20), OBJECT_ID(v.Name)), '-'))), '|') WITHIN GROUP (ORDER BY v.Name)
FROM (VALUES
 (N'RUTTO.Access_Company_Require'),(N'RUTTO.Access_Companies_List'),
 (N'RUTTO.Access_GoogleCompany_Resolve'),(N'RUTTO.Catalog_RequireAdministrator'),
 (N'RUTTO.Mobile_RequireOperator'),(N'RUTTO.Catalog_Operador_List'),
 (N'RUTTO.Catalog_Operador_Save'),(N'RUTTO.Catalog_Operador_UsuariosDisponibles'),
 (N'RUTTO.OperatorScreen_Access'),(N'RUTTO.Access_WebOperator_Permission'),
 (N'RUTTO.Catalog_RequireOperatorLink')) v(Name);
""";
async Task<Dictionary<string, string>> Definitions(SqlTransaction? tx = null)
{
    using var command = new SqlCommand("""
      SELECT v.Name, COALESCE(CONVERT(varchar(64), HASHBYTES('SHA2_256',
       REPLACE(OBJECT_DEFINITION(OBJECT_ID(v.Name)),
       N'CREATE PROCEDURE [RUTTO].[Mobile_RequireOperator]',
       N'ALTER PROCEDURE [RUTTO].[Mobile_RequireOperator]')), 2), '-')
      FROM (VALUES (N'RUTTO.Access_Company_Require'),(N'RUTTO.Access_Companies_List'),
       (N'RUTTO.Access_GoogleCompany_Resolve'),(N'RUTTO.Catalog_RequireAdministrator'),
       (N'RUTTO.Mobile_RequireOperator'),(N'RUTTO.Catalog_Operador_List'),
       (N'RUTTO.Catalog_Operador_Save'),(N'RUTTO.Catalog_Operador_UsuariosDisponibles'),
       (N'RUTTO.OperatorScreen_Access'),(N'RUTTO.Access_WebOperator_Permission'),
       (N'RUTTO.Catalog_RequireOperatorLink')) v(Name);
    """, connection, tx);
    using var reader = await command.ExecuteReaderAsync();
    var result = new Dictionary<string, string>();
    while (await reader.ReadAsync()) result[reader.GetString(0)] = reader.GetString(1);
    return result;
}
var definitions = await Definitions();
var before = await Scalar(snapshot);
await Scalar("SET LOCK_TIMEOUT 3000; SET XACT_ABORT ON;");
await using var transaction = (SqlTransaction)await connection.BeginTransactionAsync();
var failed = false;
try
{
    string[] files = args[0] == "--reversal-dev"
        ? ["001-migration.sql", "010-access.sql", "011-operators.sql", "099-reversal-baseline.sql",
           "100-reversal-new.sql", "101-reversal-migration.sql"]
        : ["001-migration.sql", "010-access.sql", "011-operators.sql", "099-smoke.sql"];
    foreach (var file in files)
    {
        var sql = await File.ReadAllTextAsync(Path.Combine(args[1], file));
        foreach (var batch in Regex.Split(sql, @"^\s*GO\s*$", RegexOptions.Multiline | RegexOptions.IgnoreCase))
        {
            if (string.IsNullOrWhiteSpace(batch)) continue;
            using var command = new SqlCommand(batch, connection, transaction) { CommandTimeout = 15 };
            await command.ExecuteNonQueryAsync();
        }
        Console.WriteLine(file + " completed");
    }
    if (args[0] == "--reversal-dev")
    {
        var restoredDefinitions = await Definitions(transaction);
        var matches = definitions.All(pair => restoredDefinitions[pair.Key] == pair.Value);
        Console.WriteLine("Reversal definitions match (CREATE/ALTER normalized): " + matches);
        if (!matches) failed = true;
    }
}
catch (SqlException error)
{
    Console.WriteLine($"SQL failure {error.Number}, line {error.LineNumber}");
    failed = true;
}
finally
{
    try { await transaction.RollbackAsync(); }
    catch (InvalidOperationException) { }
}
var after = await Scalar(snapshot);
var absent = await Scalar("SELECT OBJECT_ID(N'security.UserCompanyApplications')") is null or DBNull;
var restored = Equals(before, after) && absent;
Console.WriteLine("Baseline restored: " + restored);
if (failed || !restored) Environment.ExitCode = 1;
