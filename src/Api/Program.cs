using Dapper;
using Microsoft.Data.SqlClient;

var cs = Environment.GetEnvironmentVariable("MSSQL_API_CS");
if (string.IsNullOrEmpty(cs))
{
    Console.Error.WriteLine("MSSQL_API_CS ist nicht gesetzt.");
    return 1;
}

// Dapper: auftrag_id aus der Datenbank landet in AuftragId
DefaultTypeMap.MatchNamesWithUnderscores = true;

var builder = WebApplication.CreateBuilder(args);
var app = builder.Build();

// Liste der Aufträge, neueste zuerst, 20 pro Seite
app.MapGet("/api/auftraege", async (int seite = 1) =>
{
    const int proSeite = 20;
    var offset = (Math.Max(seite, 1) - 1L) * proSeite;

    await using var db = new SqlConnection(cs);
    var auftraege = await db.QueryAsync<AuftragZeile>(
        """
        SELECT a.auftrag_id, a.auftragsnummer, a.titel, a.status_code, k.name AS kunde
        FROM dbo.auftrag AS a
        INNER JOIN dbo.kunde AS k ON k.kunde_id = a.kunde_id
        ORDER BY a.auftrag_id DESC
        OFFSET @offset ROWS FETCH NEXT @proSeite ROWS ONLY
        """,
        new { offset, proSeite });
    return Results.Ok(auftraege);
});

app.Run();
return 0;

class AuftragZeile
{
    public int AuftragId { get; set; }
    public string Auftragsnummer { get; set; } = "";
    public string Titel { get; set; } = "";
    public string StatusCode { get; set; } = "";
    public string Kunde { get; set; } = "";
}