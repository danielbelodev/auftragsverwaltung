-- Behebt einen Rundungsfehler aus 0008: erst multiplizieren und summieren,
-- dann durch 60 teilen. Gerundet wird einmal pro Summe auf Cent.
CREATE OR ALTER VIEW dbo.auftrag_kalkulation AS
WITH zeit AS (
    SELECT auftrag_id,
           CAST(ROUND(SUM(DATEDIFF(minute, beginn, ende) * stundensatz) / 60, 2) AS decimal(19,2)) AS zeitkosten
    FROM dbo.zeitbuchung
    WHERE verrechenbar = 1 AND ende IS NOT NULL
    GROUP BY auftrag_id
),
material AS (
    SELECT auftrag_id,
           CAST(ROUND(SUM(menge * einzelpreis), 2) AS decimal(19,2)) AS materialkosten
    FROM dbo.materialentnahme
    GROUP BY auftrag_id
)
SELECT a.auftrag_id,
       a.auftragsnummer,
       COALESCE(z.zeitkosten, 0) AS zeitkosten,
       COALESCE(m.materialkosten, 0) AS materialkosten,
       COALESCE(z.zeitkosten, 0) + COALESCE(m.materialkosten, 0) AS gesamt
FROM dbo.auftrag AS a
LEFT JOIN zeit AS z ON z.auftrag_id = a.auftrag_id
LEFT JOIN material AS m ON m.auftrag_id = a.auftrag_id;