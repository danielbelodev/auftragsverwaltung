-- Viele generierte Daten für Auswertungen und Indexvergleich, läuft nach seed.sql.
-- 20.000 Aufträge von Januar 2025 bis November 2026. Die Zufallswerte hängen nur
-- von der laufenden Nummer ab, deshalb entstehen immer dieselben Daten.
-- Direkte INSERTs statt Prozeduren, weil die Entnahme-Prozedur immer den aktuellen Zeitpunkt setzt.
-- Vereinfacht: Termine eines Technikers können sich überschneiden.
SET NOCOUNT ON;
SET XACT_ABORT ON;  -- bei einem Fehler wird alles zurückgerollt

IF NOT EXISTS (SELECT 1 FROM dbo.artikel WHERE artikel_nummer = N'PU-100')
BEGIN
    PRINT N'Abbruch: Bitte zuerst seed.sql ausführen.';
    RETURN;
END;
IF EXISTS (SELECT 1 FROM dbo.auftrag WHERE auftragsnummer LIKE N'GEN-%')
BEGIN
    PRINT N'Abbruch: Die generierten Daten sind schon vorhanden.';
    RETURN;
END;

BEGIN TRAN;

-- Stammdaten
INSERT INTO dbo.kunde (name, ort)
SELECT CONCAT(N'Kunde ', FORMAT(value, '000')), CHOOSE(value % 4 + 1, N'Salzburg', N'Hallein', N'Seekirchen', N'Oberndorf')
FROM GENERATE_SERIES(1, 200);
INSERT INTO dbo.mitarbeiter (name, position)
SELECT CONCAT(N'Techniker ', FORMAT(value, '00')), N'Techniker'
FROM GENERATE_SERIES(1, 10);
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, einkaufspreis, verkaufspreis)
SELECT CONCAT(N'GEN-', FORMAT(value, '000')), CONCAT(N'Ersatzteil ', FORMAT(value, '000')), N'Stk', value * 2, value * 3.5
FROM GENERATE_SERIES(1, 15);

DECLARE @lager_id int = (SELECT MIN(lagerort_id) FROM dbo.lagerort WHERE bezeichnung = N'Hauptlager');
DECLARE @anfahrt_id int = (SELECT taetigkeitsart_id FROM dbo.taetigkeitsart WHERE bezeichnung = N'Anfahrt');
DECLARE @montage_id int = (SELECT taetigkeitsart_id FROM dbo.taetigkeitsart WHERE bezeichnung = N'Montage');

-- Fortlaufende Nummern, damit sich Zeilen über eine Zufallszahl auswählen lassen
SELECT kunde_id, ROW_NUMBER() OVER (ORDER BY kunde_id) - 1 AS nr INTO #kunde FROM dbo.kunde;
SELECT mitarbeiter_id, ROW_NUMBER() OVER (ORDER BY mitarbeiter_id) - 1 AS nr INTO #mitarbeiter FROM dbo.mitarbeiter;
SELECT artikel_id, verkaufspreis, ROW_NUMBER() OVER (ORDER BY artikel_id) - 1 AS nr INTO #artikel FROM dbo.artikel;
DECLARE @kunden int = (SELECT COUNT(*) FROM #kunde),
        @techniker int = (SELECT COUNT(*) FROM #mitarbeiter),
        @artikel int = (SELECT COUNT(*) FROM #artikel);

-- Plan pro Auftrag: Montag bis Freitag, angelegt am Morgen, erledigt am selben Tag.
-- 5 % storniert, die letzten 400 sind noch offen oder in Arbeit.
WITH zufall AS (
    SELECT value AS n,
           CONCAT(N'GEN-', FORMAT(value, '000000')) AS auftragsnummer,
           (value - 1) * 490 / 20000 AS arbeitstag,
           CHECKSUM(HASHBYTES('MD5', CONCAT('kunde', value))) & 2147483647 AS z_kunde,
           CHECKSUM(HASHBYTES('MD5', CONCAT('grenze', value))) & 2147483647 AS z_grenze,
           CHECKSUM(HASHBYTES('MD5', CONCAT('techniker', value))) & 2147483647 AS z_techniker,
           CHECKSUM(HASHBYTES('MD5', CONCAT('beginn', value))) & 2147483647 AS z_beginn,
           CHECKSUM(HASHBYTES('MD5', CONCAT('dauer', value))) & 2147483647 AS z_dauer,
           CHECKSUM(HASHBYTES('MD5', CONCAT('status', value))) & 2147483647 AS z_status
    FROM GENERATE_SERIES(1, 20000)
)
SELECT z.n, z.auftragsnummer, k.kunde_id, m.mitarbeiter_id,
       DATEADD(minute, z.z_beginn % 120, DATEADD(hour, 6, t.tag)) AS angelegt_am,
       DATEADD(minute, z.z_beginn % 360, DATEADD(hour, 8, t.tag)) AS beginn,
       15 + z.z_dauer % 46 AS fahrt_minuten,
       30 + z.z_dauer % 211 AS montage_minuten,
       CASE WHEN z.n > 19600 THEN IIF(z.z_status % 2 = 0, N'offen', N'in_arbeit')
            WHEN z.z_status % 100 < 5 THEN N'storniert'
            ELSE N'abgeschlossen' END AS status_code
INTO #plan
FROM zufall AS z
CROSS APPLY (SELECT CAST(DATEADD(day, z.arbeitstag / 5 * 7 + z.arbeitstag % 5, '2025-01-06') AS datetime2) AS tag) AS t
-- Die zufällige Obergrenze sorgt dafür, dass manche Kunden viel öfter vorkommen als andere
INNER JOIN #kunde AS k ON k.nr = z.z_kunde % (1 + z.z_grenze % @kunden)
INNER JOIN #mitarbeiter AS m ON m.nr = z.z_techniker % @techniker;

INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id, angelegt_am, beendet_am, status_code)
SELECT auftragsnummer, N'Generierter Auftrag', kunde_id, angelegt_am,
       CASE status_code
           WHEN N'abgeschlossen' THEN DATEADD(minute, fahrt_minuten + montage_minuten + 15, beginn)
           WHEN N'storniert' THEN beginn
       END,
       status_code
FROM #plan
ORDER BY n;

-- Zeit: je eine Anfahrt und eine Montage
INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, ende, stundensatz)
SELECT a.auftrag_id, p.mitarbeiter_id, ta.taetigkeitsart_id, x.beginn, x.ende, ta.stundensatz
FROM #plan AS p
INNER JOIN dbo.auftrag AS a ON a.auftragsnummer = p.auftragsnummer
CROSS APPLY (VALUES
    (@anfahrt_id, p.beginn, DATEADD(minute, p.fahrt_minuten, p.beginn)),
    (@montage_id, DATEADD(minute, p.fahrt_minuten, p.beginn),
                  DATEADD(minute, p.fahrt_minuten + p.montage_minuten, p.beginn))
) AS x (taetigkeitsart_id, beginn, ende)
INNER JOIN dbo.taetigkeitsart AS ta ON ta.taetigkeitsart_id = x.taetigkeitsart_id
WHERE p.status_code IN (N'abgeschlossen', N'in_arbeit')
ORDER BY p.n, x.beginn;

-- Material: 0 bis 3 Entnahmen, 10 Minuten nach Beginn der Montage
INSERT INTO dbo.materialentnahme (auftrag_id, artikel_id, mitarbeiter_id, lagerort_id, menge, einzelpreis, zeitpunkt)
SELECT a.auftrag_id, ar.artikel_id, p.mitarbeiter_id, @lager_id, 1 + z.zufall / 1000 % 5, ar.verkaufspreis,
       DATEADD(minute, p.fahrt_minuten + 10, p.beginn)
FROM #plan AS p
CROSS JOIN GENERATE_SERIES(1, 3) AS s
CROSS APPLY (SELECT CHECKSUM(HASHBYTES('MD5', CONCAT('material', p.n, '-', s.value))) & 2147483647 AS zufall) AS z
INNER JOIN #artikel AS ar ON ar.nr = z.zufall / 100000 % @artikel
INNER JOIN dbo.auftrag AS a ON a.auftragsnummer = p.auftragsnummer
WHERE p.status_code IN (N'abgeschlossen', N'in_arbeit') AND z.zufall % 100 < 50
ORDER BY p.n, s.value;

-- Journal: am Monatsersten kommt der Verbrauch des Monats plus 5 Stück ins Lager,
-- so ist der Bestand nie negativ
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, menge, zeitpunkt, bewegungsart)
SELECT m.artikel_id, @lager_id, SUM(m.menge) + 5, DATETRUNC(month, m.zeitpunkt), N'ZUGANG'
FROM dbo.materialentnahme AS m
INNER JOIN dbo.auftrag AS a ON a.auftrag_id = m.auftrag_id
WHERE a.auftragsnummer LIKE N'GEN-%'
GROUP BY m.artikel_id, DATETRUNC(month, m.zeitpunkt);
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, materialentnahme_id, menge, zeitpunkt, bewegungsart)
SELECT m.artikel_id, m.lagerort_id, m.materialentnahme_id, -m.menge, m.zeitpunkt, N'ENTNAHME'
FROM dbo.materialentnahme AS m
INNER JOIN dbo.auftrag AS a ON a.auftrag_id = m.auftrag_id
WHERE a.auftragsnummer LIKE N'GEN-%'
ORDER BY m.materialentnahme_id;

-- Bestand: fehlende Zeilen anlegen, dann alle auf die Summe der Bewegungen setzen
INSERT INTO dbo.lagerbestand (artikel_id, lagerort_id, menge)
SELECT ar.artikel_id, @lager_id, 0
FROM dbo.artikel AS ar
WHERE NOT EXISTS (SELECT 1 FROM dbo.lagerbestand AS b
                  WHERE b.artikel_id = ar.artikel_id AND b.lagerort_id = @lager_id);
UPDATE b
SET menge = s.summe
FROM dbo.lagerbestand AS b
INNER JOIN (SELECT artikel_id, lagerort_id, SUM(menge) AS summe
            FROM dbo.lagerbewegung
            GROUP BY artikel_id, lagerort_id) AS s
    ON s.artikel_id = b.artikel_id AND s.lagerort_id = b.lagerort_id;

COMMIT;
