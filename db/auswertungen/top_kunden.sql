-- Die fünf umsatzstärksten Kunden pro Jahr mit ihrem Anteil am Jahresumsatz.
-- Bei gleichem Umsatz teilen sich Kunden den Rang, dann können es mehr als fünf sein.
WITH umsatz AS (
    SELECT YEAR(a.beendet_am) AS jahr, a.kunde_id, SUM(k.gesamt) AS umsatz
    FROM dbo.auftrag AS a
    INNER JOIN dbo.auftrag_kalkulation AS k ON k.auftrag_id = a.auftrag_id
    WHERE a.status_code = N'abgeschlossen'
    GROUP BY YEAR(a.beendet_am), a.kunde_id
),
rangliste AS (
    SELECT jahr, kunde_id, umsatz,
           RANK() OVER (PARTITION BY jahr ORDER BY umsatz DESC) AS rang,
           CAST(100.0 * umsatz / NULLIF(SUM(umsatz) OVER (PARTITION BY jahr), 0) AS decimal(5,2)) AS anteil_prozent
    FROM umsatz
)
-- Der Rang entsteht erst nach dem WHERE, deshalb wird er hier außen gefiltert
SELECT r.jahr, r.rang, ku.name, r.umsatz, r.anteil_prozent
FROM rangliste AS r
INNER JOIN dbo.kunde AS ku ON ku.kunde_id = r.kunde_id
WHERE r.rang <= 5
ORDER BY r.jahr, r.rang, ku.name;
