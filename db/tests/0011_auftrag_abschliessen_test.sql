-- Testet 0011 (Prozedur auftrag_abschliessen)
-- Erwartet: 7 Zeilen mit OK, keine mit FEHLER
-- Kein äußeres ROLLBACK, weil die Prozedur bei Fehlern selbst zurückrollt.
-- Die Testdaten werden deshalb am Ende gelöscht.
SET NOCOUNT ON;

-- Testdaten
INSERT INTO dbo.kunde (name) VALUES (N'TEST Kunde');
DECLARE @kunde_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id) VALUES (N'TEST-0011-A', N'Wird abgeschlossen', @kunde_id);
DECLARE @a_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id) VALUES (N'TEST-0011-B', N'Wird storniert', @kunde_id);
DECLARE @b_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id) VALUES (N'TEST-0011-C', N'Zeitbuchung läuft noch', @kunde_id);
DECLARE @c_id int = SCOPE_IDENTITY();
INSERT INTO dbo.mitarbeiter (name) VALUES (N'TEST Techniker');
DECLARE @mitarbeiter_id int = SCOPE_IDENTITY();
INSERT INTO dbo.taetigkeitsart (bezeichnung, stundensatz) VALUES (N'TEST Montage 0011', 85);
DECLARE @art_id int = SCOPE_IDENTITY();

-- A hat eine fertige Zeitbuchung, C eine laufende
INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, ende, stundensatz)
VALUES (@a_id, @mitarbeiter_id, @art_id, '2026-01-02T08:00:00', '2026-01-02T09:00:00', 85),
       (@c_id, @mitarbeiter_id, @art_id, '2026-01-02T08:00:00', NULL, 85);

-- Gültig: Status und Enddatum werden zusammen gesetzt
-- 1: abschließen (Standardwert)
EXEC dbo.auftrag_abschliessen @auftrag_id = @a_id;
IF EXISTS (SELECT 1 FROM dbo.auftrag
           WHERE auftrag_id = @a_id AND status_code = N'abgeschlossen' AND beendet_am IS NOT NULL)
    PRINT N'OK 1: abgeschlossen mit Enddatum';
ELSE
    PRINT N'FEHLER 1: Status oder Enddatum fehlt';
-- 2: stornieren
EXEC dbo.auftrag_abschliessen @auftrag_id = @b_id, @status_code = N'storniert';
IF EXISTS (SELECT 1 FROM dbo.auftrag
           WHERE auftrag_id = @b_id AND status_code = N'storniert' AND beendet_am IS NOT NULL)
    PRINT N'OK 2: storniert mit Enddatum';
ELSE
    PRINT N'FEHLER 2: Status oder Enddatum fehlt';

-- Ungültig: jeder Aufruf muss mit der erwarteten Fehlernummer scheitern
-- 3: Auftrag gibt es nicht
BEGIN TRY
    EXEC dbo.auftrag_abschliessen @auftrag_id = -1;
    PRINT N'FEHLER 3: Abschließen ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50002, N'OK 3: ', N'FEHLER 3: '), ERROR_MESSAGE());
END CATCH;
-- 4: Auftrag ist schon abgeschlossen
BEGIN TRY
    EXEC dbo.auftrag_abschliessen @auftrag_id = @a_id;
    PRINT N'FEHLER 4: Abschließen ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50003, N'OK 4: ', N'FEHLER 4: '), ERROR_MESSAGE());
END CATCH;
-- 5: offen ist kein Endstatus
BEGIN TRY
    EXEC dbo.auftrag_abschliessen @auftrag_id = @c_id, @status_code = N'offen';
    PRINT N'FEHLER 5: Abschließen ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50008, N'OK 5: ', N'FEHLER 5: '), ERROR_MESSAGE());
END CATCH;
-- 6: Zeitbuchung läuft noch
BEGIN TRY
    EXEC dbo.auftrag_abschliessen @auftrag_id = @c_id;
    PRINT N'FEHLER 6: Abschließen ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50009, N'OK 6: ', N'FEHLER 6: '), ERROR_MESSAGE());
END CATCH;

-- 7: der abgelehnte Auftrag C ist unverändert und keine Transaktion offen
IF @@TRANCOUNT = 0 AND EXISTS (SELECT 1 FROM dbo.auftrag
           WHERE auftrag_id = @c_id AND status_code = N'offen' AND beendet_am IS NULL)
    PRINT N'OK 7: Auftrag C ist unverändert';
ELSE
    PRINT N'FEHLER 7: Auftrag C wurde geändert oder eine Transaktion ist offen';

-- Aufräumen
DELETE FROM dbo.zeitbuchung WHERE auftrag_id IN (@a_id, @b_id, @c_id);
DELETE FROM dbo.auftrag WHERE kunde_id = @kunde_id;
DELETE FROM dbo.kunde WHERE kunde_id = @kunde_id;
DELETE FROM dbo.mitarbeiter WHERE mitarbeiter_id = @mitarbeiter_id;
DELETE FROM dbo.taetigkeitsart WHERE taetigkeitsart_id = @art_id;
