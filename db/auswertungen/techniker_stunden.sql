-- Verrechenbare Stunden pro Techniker und Monat, mit Rang im Monat
-- und Durchschnitt über drei Zeilen (dieser und die zwei vorigen Monate mit Buchungen).
WITH monat AS (
    SELECT mitarbeiter_id,
           DATETRUNC(month, beginn) AS monat,
           SUM(DATEDIFF(minute, beginn, ende)) / 60.0 AS stunden
    FROM dbo.zeitbuchung
    WHERE verrechenbar = 1 AND ende IS NOT NULL
    GROUP BY mitarbeiter_id, DATETRUNC(month, beginn)
)
SELECT CAST(mo.monat AS date) AS monat,
       mi.name,
       CAST(mo.stunden AS decimal(9,2)) AS stunden,
       RANK() OVER (PARTITION BY mo.monat ORDER BY mo.stunden DESC) AS rang_im_monat,
       CAST(AVG(mo.stunden) OVER (PARTITION BY mo.mitarbeiter_id ORDER BY mo.monat
                                  ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS decimal(9,2)) AS schnitt_3_monate
FROM monat AS mo
INNER JOIN dbo.mitarbeiter AS mi ON mi.mitarbeiter_id = mo.mitarbeiter_id
ORDER BY mo.monat, rang_im_monat, mi.name;
