-- Beispieldaten für die Entwicklung, nur für eine leere Datenbank
SET NOCOUNT ON;
SET XACT_ABORT ON;  -- bei einem Fehler wird alles zurückgerollt

IF EXISTS (SELECT 1 FROM dbo.kunde)
BEGIN
    PRINT N'Abbruch: Es sind schon Daten vorhanden.';
    RETURN;
END;

BEGIN TRAN;

-- Kunden
INSERT INTO dbo.kunde (name, strasse, plz, ort, email)
VALUES (N'Bäckerei Huber', N'Hauptstraße 12', N'5020', N'Salzburg', N'huber@example.com');
DECLARE @huber_id int = SCOPE_IDENTITY();
INSERT INTO dbo.kunde (name, strasse, plz, ort, email)
VALUES (N'Gasthof Alpenblick', N'Dorfplatz 3', N'5400', N'Hallein', N'office@example.com');
DECLARE @alpenblick_id int = SCOPE_IDENTITY();
INSERT INTO dbo.kunde (name, strasse, plz, ort, email)
VALUES (N'Maria Leitner', N'Seeweg 7', N'5201', N'Seekirchen', N'leitner@example.com');
DECLARE @leitner_id int = SCOPE_IDENTITY();

-- Techniker
INSERT INTO dbo.mitarbeiter (name, arbeitet_seit, position)
VALUES (N'Anna Berger', '2019-03-01', N'Technikerin');
DECLARE @anna_id int = SCOPE_IDENTITY();
INSERT INTO dbo.mitarbeiter (name, arbeitet_seit, position)
VALUES (N'Lukas Moser', '2023-09-01', N'Techniker');
DECLARE @lukas_id int = SCOPE_IDENTITY();

-- Tätigkeitsarten
INSERT INTO dbo.taetigkeitsart (bezeichnung, stundensatz)
VALUES (N'Montage', 85), (N'Anfahrt', 55), (N'Beratung', 95);

-- Lagerort und Artikel
INSERT INTO dbo.lagerort (bezeichnung) VALUES (N'Hauptlager');
DECLARE @lager_id int = SCOPE_IDENTITY();
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, einkaufspreis, verkaufspreis)
VALUES (N'PU-100', N'Umwälzpumpe',    N'Stk', 140,  219),
       (N'RO-022', N'Kupferrohr 22mm', N'm',   7.5,  12.9),
       (N'TH-010', N'Thermostatkopf', N'Stk', 11,   24.5),
       (N'DI-001', N'Dichtungssatz',  N'Stk', 1.2,  4.9),
       (N'FR-005', N'Frostschutz',    N'l',   3.8,  8.5);
DECLARE @pumpe_id int = (SELECT artikel_id FROM dbo.artikel WHERE artikel_nummer = N'PU-100');
DECLARE @rohr_id int = (SELECT artikel_id FROM dbo.artikel WHERE artikel_nummer = N'RO-022');
DECLARE @thermostat_id int = (SELECT artikel_id FROM dbo.artikel WHERE artikel_nummer = N'TH-010');
DECLARE @dichtung_id int = (SELECT artikel_id FROM dbo.artikel WHERE artikel_nummer = N'DI-001');
DECLARE @frostschutz_id int = (SELECT artikel_id FROM dbo.artikel WHERE artikel_nummer = N'FR-005');

-- Lager füllen: Bestand anlegen, Bewegungen direkt daraus ableiten
INSERT INTO dbo.lagerbestand (artikel_id, lagerort_id, menge)
VALUES (@pumpe_id, @lager_id, 5), (@rohr_id, @lager_id, 60), (@thermostat_id, @lager_id, 20),
       (@dichtung_id, @lager_id, 50), (@frostschutz_id, @lager_id, 40);
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, menge, zeitpunkt, bewegungsart)
SELECT artikel_id, lagerort_id, menge, '2026-12-01T07:00:00', N'ZUGANG'
FROM dbo.lagerbestand;

-- Auftrag 1: Vorlage, läuft noch
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id, angelegt_am, status_code)
VALUES (N'2026-0001', N'Heizung wird nicht warm', @huber_id, '2026-12-14T08:00:00', N'in_arbeit');
DECLARE @auftrag1_id int = SCOPE_IDENTITY();

INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, ende, stundensatz)
SELECT @auftrag1_id, @anna_id, taetigkeitsart_id, '2026-12-15T08:00:00', '2026-12-15T08:30:00', stundensatz
FROM dbo.taetigkeitsart WHERE bezeichnung = N'Anfahrt';
INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, ende, stundensatz)
SELECT @auftrag1_id, @anna_id, taetigkeitsart_id, '2026-12-15T08:30:00', '2026-12-15T10:30:00', stundensatz
FROM dbo.taetigkeitsart WHERE bezeichnung = N'Montage';

EXEC dbo.material_entnehmen @auftrag_id = @auftrag1_id, @artikel_id = @pumpe_id,
    @mitarbeiter_id = @anna_id, @lagerort_id = @lager_id, @menge = 1;
EXEC dbo.material_entnehmen @auftrag_id = @auftrag1_id, @artikel_id = @rohr_id,
    @mitarbeiter_id = @anna_id, @lagerort_id = @lager_id, @menge = 2.5;

-- Auftrag 2: abgeschlossen
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id, angelegt_am, status_code)
VALUES (N'2026-0002', N'Thermostate in Gästezimmern tauschen', @alpenblick_id, '2026-12-16T09:00:00', N'in_arbeit');
DECLARE @auftrag2_id int = SCOPE_IDENTITY();

INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, ende, stundensatz)
SELECT @auftrag2_id, @lukas_id, taetigkeitsart_id, '2026-12-17T08:00:00', '2026-12-17T08:45:00', stundensatz
FROM dbo.taetigkeitsart WHERE bezeichnung = N'Anfahrt';
INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, ende, stundensatz)
SELECT @auftrag2_id, @lukas_id, taetigkeitsart_id, '2026-12-17T08:45:00', '2026-12-17T10:15:00', stundensatz
FROM dbo.taetigkeitsart WHERE bezeichnung = N'Montage';

EXEC dbo.material_entnehmen @auftrag_id = @auftrag2_id, @artikel_id = @thermostat_id,
    @mitarbeiter_id = @lukas_id, @lagerort_id = @lager_id, @menge = 3;
EXEC dbo.material_entnehmen @auftrag_id = @auftrag2_id, @artikel_id = @dichtung_id,
    @mitarbeiter_id = @lukas_id, @lagerort_id = @lager_id, @menge = 3;

-- Erst nach den Entnahmen abschließen, danach lehnt die Prozedur sie ab
UPDATE dbo.auftrag
SET status_code = N'abgeschlossen', beendet_am = '2026-12-17T10:30:00'
WHERE auftrag_id = @auftrag2_id;

-- Auftrag 3: offen, nur eine nicht verrechenbare Beratung, kein Material
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id, angelegt_am)
VALUES (N'2026-0003', N'Beratung zum Heizungstausch', @leitner_id, '2026-12-21T10:00:00');
DECLARE @auftrag3_id int = SCOPE_IDENTITY();

INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, ende, stundensatz, verrechenbar)
SELECT @auftrag3_id, @anna_id, taetigkeitsart_id, '2026-12-22T13:00:00', '2026-12-22T14:00:00', stundensatz, 0
FROM dbo.taetigkeitsart WHERE bezeichnung = N'Beratung';

COMMIT;