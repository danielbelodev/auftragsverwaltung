-- Testet 0012 (Prozeduren zeit_buchen und zeit_beenden)
-- Erwartet: 8 Zeilen mit OK, keine mit FEHLER
-- Kein äußeres ROLLBACK, weil zeit_buchen bei Fehlern selbst zurückrollt.
-- Die Testdaten werden deshalb am Ende gelöscht.
SET NOCOUNT ON;

-- Testdaten
INSERT INTO dbo.kunde (name) VALUES (N'TEST Kunde');
DECLARE @kunde_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id) VALUES (N'TEST-0012-A', N'Offen', @kunde_id);
DECLARE @a_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id) VALUES (N'TEST-0012-B', N'Schon fertig', @kunde_id);
DECLARE @b_id int = SCOPE_IDENTITY();
EXEC dbo.auftrag_abschliessen @auftrag_id = @b_id;
INSERT INTO dbo.mitarbeiter (name) VALUES (N'TEST Techniker');
DECLARE @mitarbeiter_id int = SCOPE_IDENTITY();
INSERT INTO dbo.taetigkeitsart (bezeichnung, stundensatz) VALUES (N'TEST Montage 0012', 85);
DECLARE @art_id int = SCOPE_IDENTITY();
INSERT INTO dbo.taetigkeitsart (bezeichnung, stundensatz, aktiv) VALUES (N'TEST Alt 0012', 50, 0);
DECLARE @art_alt_id int = SCOPE_IDENTITY();

-- 1: laufende Buchung, der Stundensatz kommt aus der Tätigkeitsart
EXEC dbo.zeit_buchen @auftrag_id = @a_id, @mitarbeiter_id = @mitarbeiter_id,
    @taetigkeitsart_id = @art_id, @beginn = '2026-01-02T08:00:00';
DECLARE @zeit_id int = (SELECT zeitbuchung_id FROM dbo.zeitbuchung WHERE auftrag_id = @a_id);
IF EXISTS (SELECT 1 FROM dbo.zeitbuchung WHERE zeitbuchung_id = @zeit_id AND stundensatz = 85 AND ende IS NULL)
    PRINT N'OK 1: Buchung läuft mit Stundensatz 85';
ELSE
    PRINT N'FEHLER 1: Buchung fehlt oder Stundensatz ist falsch';
-- 2: beenden
EXEC dbo.zeit_beenden @zeitbuchung_id = @zeit_id, @ende = '2026-01-02T09:00:00';
IF EXISTS (SELECT 1 FROM dbo.zeitbuchung WHERE zeitbuchung_id = @zeit_id AND ende = '2026-01-02T09:00:00')
    PRINT N'OK 2: Buchung ist beendet';
ELSE
    PRINT N'FEHLER 2: Ende fehlt';

-- Ungültig: jeder Aufruf muss mit der erwarteten Fehlernummer scheitern
-- 3: Buchung ist schon beendet
BEGIN TRY
    EXEC dbo.zeit_beenden @zeitbuchung_id = @zeit_id;
    PRINT N'FEHLER 3: Aufruf ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50012, N'OK 3: ', N'FEHLER 3: '), ERROR_MESSAGE());
END CATCH;
-- 4: Auftrag gibt es nicht
BEGIN TRY
    EXEC dbo.zeit_buchen @auftrag_id = -1, @mitarbeiter_id = @mitarbeiter_id,
        @taetigkeitsart_id = @art_id, @beginn = '2026-01-02T08:00:00';
    PRINT N'FEHLER 4: Aufruf ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50002, N'OK 4: ', N'FEHLER 4: '), ERROR_MESSAGE());
END CATCH;
-- 5: Auftrag ist abgeschlossen
BEGIN TRY
    EXEC dbo.zeit_buchen @auftrag_id = @b_id, @mitarbeiter_id = @mitarbeiter_id,
        @taetigkeitsart_id = @art_id, @beginn = '2026-01-02T08:00:00';
    PRINT N'FEHLER 5: Aufruf ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50003, N'OK 5: ', N'FEHLER 5: '), ERROR_MESSAGE());
END CATCH;
-- 6: Tätigkeitsart gibt es nicht
BEGIN TRY
    EXEC dbo.zeit_buchen @auftrag_id = @a_id, @mitarbeiter_id = @mitarbeiter_id,
        @taetigkeitsart_id = -1, @beginn = '2026-01-02T08:00:00';
    PRINT N'FEHLER 6: Aufruf ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50010, N'OK 6: ', N'FEHLER 6: '), ERROR_MESSAGE());
END CATCH;
-- 7: Tätigkeitsart ist inaktiv
BEGIN TRY
    EXEC dbo.zeit_buchen @auftrag_id = @a_id, @mitarbeiter_id = @mitarbeiter_id,
        @taetigkeitsart_id = @art_alt_id, @beginn = '2026-01-02T08:00:00';
    PRINT N'FEHLER 7: Aufruf ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50011, N'OK 7: ', N'FEHLER 7: '), ERROR_MESSAGE());
END CATCH;

-- 8: die abgelehnten Aufrufe haben nichts hinterlassen
IF @@TRANCOUNT = 0 AND (SELECT COUNT(*) FROM dbo.zeitbuchung WHERE auftrag_id IN (@a_id, @b_id)) = 1
    PRINT N'OK 8: genau eine Buchung vorhanden';
ELSE
    PRINT N'FEHLER 8: falsche Anzahl Buchungen oder offene Transaktion';

-- Aufräumen
DELETE FROM dbo.zeitbuchung WHERE auftrag_id IN (@a_id, @b_id);
DELETE FROM dbo.auftrag WHERE kunde_id = @kunde_id;
DELETE FROM dbo.kunde WHERE kunde_id = @kunde_id;
DELETE FROM dbo.mitarbeiter WHERE mitarbeiter_id = @mitarbeiter_id;
DELETE FROM dbo.taetigkeitsart WHERE taetigkeitsart_id IN (@art_id, @art_alt_id);
