-- Umsatz pro Monat mit Vergleich zum Vormonat und laufender Jahressumme.
-- Es zählt der Monat, in dem der Auftrag abgeschlossen wurde. Stornierte zählen nicht.
WITH monat AS (
    SELECT DATETRUNC(month, a.beendet_am) AS monat,
           COUNT(*) AS auftraege,
           SUM(k.gesamt) AS umsatz
    FROM dbo.auftrag AS a
    INNER JOIN dbo.auftrag_kalkulation AS k ON k.auftrag_id = a.auftrag_id
    WHERE a.status_code = N'abgeschlossen'
    GROUP BY DATETRUNC(month, a.beendet_am)
)
SELECT CAST(monat AS date) AS monat,
       auftraege,
       umsatz,
       LAG(umsatz) OVER (ORDER BY monat) AS vormonat,
       CAST(100.0 * (umsatz - LAG(umsatz) OVER (ORDER BY monat))
            / NULLIF(LAG(umsatz) OVER (ORDER BY monat), 0) AS decimal(9,1)) AS veraenderung_prozent,
       SUM(umsatz) OVER (PARTITION BY YEAR(monat) ORDER BY monat
                         ROWS UNBOUNDED PRECEDING) AS jahressumme
FROM monat
ORDER BY monat;
