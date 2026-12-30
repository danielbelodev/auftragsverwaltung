using System.Reflection;
using DbUp;

var cs = Environment.GetEnvironmentVariable("MSSQL_CS");
var apiPasswort = Environment.GetEnvironmentVariable("MSSQL_API_PASSWORD");

if (string.IsNullOrEmpty(apiPasswort))
{
    Console.Error.WriteLine("MSSQL_API_PASSWORD ist nicht gesetzt.");
    return 1;
}

if (string.IsNullOrEmpty(cs))
{
    Console.Error.WriteLine("MSSQL_CS ist nicht gesetzt.");
    return 1;
}

EnsureDatabase.For.SqlDatabase(cs);

var upgrader = DeployChanges.To
    .SqlDatabase(cs)
    .WithScriptsEmbeddedInAssembly(Assembly.GetExecutingAssembly())
    .WithTransactionPerScript()
    .WithVariable("ApiPasswort", apiPasswort)
    .LogToConsole()
    .Build();

var result = upgrader.PerformUpgrade();

if(!result.Successful){
    Console.Error.WriteLine(result.Error.Message);
    return 1;
}

return 0;