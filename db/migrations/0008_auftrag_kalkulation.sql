-- Kosten pro Auftrag. Zeit und Material werden zuerst einzeln summiert,
-- weil ein direkter JOIN beider Tabellen die Beträge vervielfachen würde.
CREATE VIEW dbo.auftrag_kalkulation AS
WITH zeit AS (
    SELECT auftrag_id,
           SUM(DATEDIFF(minute, beginn, ende) / 60.0 * stundensatz) AS zeitkosten
    FROM dbo.zeitbuchung
    WHERE verrechenbar = 1 AND ende IS NOT NULL
    GROUP BY auftrag_id
),
material AS (
    SELECT auftrag_id,
           SUM(menge * einzelpreis) AS materialkosten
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