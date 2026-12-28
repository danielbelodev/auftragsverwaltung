-- Testet 0007 (Prozedur material_entnehmen)
-- Erwartet: 7 Zeilen mit OK, keine mit FEHLER
-- Kein äußeres ROLLBACK, weil die Prozedur bei Fehlern selbst zurückrollt.
-- Die Testdaten werden deshalb am Ende gelöscht.
SET NOCOUNT ON;

-- Testdaten
INSERT INTO dbo.kunde (name) VALUES (N'TEST Kunde');
DECLARE @kunde_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id)
VALUES (N'TEST-0007-A', N'Heizung kaputt', @kunde_id);
DECLARE @auftrag_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id, status_code, angelegt_am, beendet_am)
VALUES (N'TEST-0007-B', N'Schon fertig', @kunde_id, N'abgeschlossen', '2026-01-02T08:00:00', '2026-01-02T16:00:00');
DECLARE @auftrag_zu_id int = SCOPE_IDENTITY();
INSERT INTO dbo.mitarbeiter (name) VALUES (N'TEST Techniker');
DECLARE @mitarbeiter_id int = SCOPE_IDENTITY();
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, verkaufspreis)
VALUES (N'TEST-0007-A', N'Pumpe', N'Stk', 120);
DECLARE @artikel_id int = SCOPE_IDENTITY();
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, verkaufspreis, aktiv)
VALUES (N'TEST-0007-B', N'Alte Pumpe', N'Stk', 80, 0);
DECLARE @artikel_alt_id int = SCOPE_IDENTITY();
INSERT INTO dbo.lagerort (bezeichnung) VALUES (N'TEST Lager');
DECLARE @lagerort_id int = SCOPE_IDENTITY();
INSERT INTO dbo.lagerort (bezeichnung) VALUES (N'TEST Lager leer');
DECLARE @lagerort_leer_id int = SCOPE_IDENTITY();
INSERT INTO dbo.lagerbestand (artikel_id, lagerort_id, menge)
VALUES (@artikel_id, @lagerort_id, 10);
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, menge, bewegungsart)
VALUES (@artikel_id, @lagerort_id, 10, N'ZUGANG');

-- Gültig: 3 von 10 entnehmen
EXEC dbo.material_entnehmen @auftrag_id = @auftrag_id, @artikel_id = @artikel_id,
    @mitarbeiter_id = @mitarbeiter_id, @lagerort_id = @lagerort_id, @menge = 3;

-- Ungültig: jeder Aufruf muss mit der erwarteten Fehlernummer scheitern
-- 1: Menge 0
BEGIN TRY
    EXEC dbo.material_entnehmen @auftrag_id = @auftrag_id, @artikel_id = @artikel_id,
        @mitarbeiter_id = @mitarbeiter_id, @lagerort_id = @lagerort_id, @menge = 0;
    PRINT N'FEHLER 1: Entnahme ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50001, N'OK 1: ', N'FEHLER 1: '), ERROR_MESSAGE());
END CATCH;
-- 2: Auftrag gibt es nicht
BEGIN TRY
    EXEC dbo.material_entnehmen @auftrag_id = -1, @artikel_id = @artikel_id,
        @mitarbeiter_id = @mitarbeiter_id, @lagerort_id = @lagerort_id, @menge = 1;
    PRINT N'FEHLER 2: Entnahme ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50002, N'OK 2: ', N'FEHLER 2: '), ERROR_MESSAGE());
END CATCH;
-- 3: Auftrag ist abgeschlossen
BEGIN TRY
    EXEC dbo.material_entnehmen @auftrag_id = @auftrag_zu_id, @artikel_id = @artikel_id,
        @mitarbeiter_id = @mitarbeiter_id, @lagerort_id = @lagerort_id, @menge = 1;
    PRINT N'FEHLER 3: Entnahme ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50003, N'OK 3: ', N'FEHLER 3: '), ERROR_MESSAGE());
END CATCH;
-- 4: Artikel gibt es nicht
BEGIN TRY
    EXEC dbo.material_entnehmen @auftrag_id = @auftrag_id, @artikel_id = -1,
        @mitarbeiter_id = @mitarbeiter_id, @lagerort_id = @lagerort_id, @menge = 1;
    PRINT N'FEHLER 4: Entnahme ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50004, N'OK 4: ', N'FEHLER 4: '), ERROR_MESSAGE());
END CATCH;
-- 5: Artikel ist inaktiv
BEGIN TRY
    EXEC dbo.material_entnehmen @auftrag_id = @auftrag_id, @artikel_id = @artikel_alt_id,
        @mitarbeiter_id = @mitarbeiter_id, @lagerort_id = @lagerort_id, @menge = 1;
    PRINT N'FEHLER 5: Entnahme ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50005, N'OK 5: ', N'FEHLER 5: '), ERROR_MESSAGE());
END CATCH;
-- 6: Artikel liegt nicht an diesem Lagerort
BEGIN TRY
    EXEC dbo.material_entnehmen @auftrag_id = @auftrag_id, @artikel_id = @artikel_id,
        @mitarbeiter_id = @mitarbeiter_id, @lagerort_id = @lagerort_leer_id, @menge = 1;
    PRINT N'FEHLER 6: Entnahme ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50006, N'OK 6: ', N'FEHLER 6: '), ERROR_MESSAGE());
END CATCH;
-- 7: nur 7 da, 8 angefordert
BEGIN TRY
    EXEC dbo.material_entnehmen @auftrag_id = @auftrag_id, @artikel_id = @artikel_id,
        @mitarbeiter_id = @mitarbeiter_id, @lagerort_id = @lagerort_id, @menge = 8;
    PRINT N'FEHLER 7: Entnahme ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50007, N'OK 7: ', N'FEHLER 7: '), ERROR_MESSAGE());
END CATCH;

-- Kontrolle: bestand 7.000, summe_bewegungen 7.000, belege 1, preis 120.0000, offene_transaktionen 0
SELECT
    (SELECT menge FROM dbo.lagerbestand
     WHERE artikel_id = @artikel_id AND lagerort_id = @lagerort_id) AS bestand,
    (SELECT SUM(menge) FROM dbo.lagerbewegung WHERE artikel_id = @artikel_id) AS summe_bewegungen,
    (SELECT COUNT(*) FROM dbo.materialentnahme WHERE artikel_id = @artikel_id) AS belege,
    (SELECT MAX(einzelpreis) FROM dbo.materialentnahme WHERE artikel_id = @artikel_id) AS preis,
    @@TRANCOUNT AS offene_transaktionen;

-- Aufräumen
DELETE FROM dbo.lagerbewegung WHERE artikel_id IN (@artikel_id, @artikel_alt_id);
DELETE FROM dbo.materialentnahme WHERE artikel_id IN (@artikel_id, @artikel_alt_id);
DELETE FROM dbo.lagerbestand WHERE artikel_id IN (@artikel_id, @artikel_alt_id);
DELETE FROM dbo.auftrag WHERE kunde_id = @kunde_id;
DELETE FROM dbo.kunde WHERE kunde_id = @kunde_id;
DELETE FROM dbo.mitarbeiter WHERE mitarbeiter_id = @mitarbeiter_id;
DELETE FROM dbo.artikel WHERE artikel_id IN (@artikel_id, @artikel_alt_id);
DELETE FROM dbo.lagerort WHERE lagerort_id IN (@lagerort_id, @lagerort_leer_id);
