-- 1. Bestand eines Artikels nach jeder Bewegung
DECLARE @artikel_id int = (SELECT artikel_id FROM dbo.artikel WHERE artikel_nummer = N'PU-100');
DECLARE @lagerort_id int = (SELECT MIN(lagerort_id) FROM dbo.lagerort WHERE bezeichnung = N'Hauptlager');

SELECT zeitpunkt, bewegungsart, menge,
       SUM(menge) OVER (ORDER BY zeitpunkt, lagerbewegung_id
                        ROWS UNBOUNDED PRECEDING) AS bestand_danach
FROM dbo.lagerbewegung
WHERE artikel_id = @artikel_id AND lagerort_id = @lagerort_id
ORDER BY zeitpunkt, lagerbewegung_id;

-- 2. Kontrolle: Wo weicht der Bestand von der Summe der Bewegungen ab? Erwartet: keine Zeile
SELECT b.artikel_id, b.lagerort_id, b.menge AS bestand, COALESCE(s.summe, 0) AS summe_bewegungen
FROM dbo.lagerbestand AS b
LEFT JOIN (SELECT artikel_id, lagerort_id, SUM(menge) AS summe
           FROM dbo.lagerbewegung
           GROUP BY artikel_id, lagerort_id) AS s
    ON s.artikel_id = b.artikel_id AND s.lagerort_id = b.lagerort_id
WHERE b.menge <> COALESCE(s.summe, 0);
