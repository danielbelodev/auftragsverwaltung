-- Testet 0003 (auftrag)
-- Erwartet: genau 6 Fehlermeldungen, am Ende wird alles zurückgerollt
SET XACT_ABORT OFF;  -- nach einem Fehler weitermachen
BEGIN TRAN;

-- Gültig: muss alles klappen
INSERT INTO dbo.kunde (name) VALUES (N'TEST Kunde');
DECLARE @kunde_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id)
VALUES (N'TEST-1', N'Heizung kaputt', @kunde_id);

-- Ungültig: jedes Statement muss scheitern
-- 1: Spalte titel darf nicht NULL sein
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id)
VALUES (N'TEST-2', NULL, @kunde_id);
-- 2: UQ_auftrag_auftragsnummer
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id)
VALUES (N'TEST-1', N'Doppelt', @kunde_id);
-- 3: FK_auftrag_kunde (Kunde gibt es nicht)
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id)
VALUES (N'TEST-3', N'Ohne Kunde', -1);
-- 4: FK_auftrag_auftrag_status (Status gibt es nicht)
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id, status_code)
VALUES (N'TEST-4', N'Falscher Status', @kunde_id, N'quatsch');
-- 5: CK_auftrag_beendet_nach_angelegt
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id, angelegt_am, beendet_am)
VALUES (N'TEST-5', N'Zeitreise', @kunde_id, '2026-01-02T10:00:00', '2026-01-01T10:00:00');
-- 6: FK_auftrag_kunde (Kunde mit Auftrag ist nicht löschbar)
DELETE FROM dbo.kunde WHERE kunde_id = @kunde_id;

-- Kontrolle: nur TEST-1, status_code = offen, angelegt_am gefüllt, beendet_am NULL
SELECT auftragsnummer, status_code, angelegt_am, beendet_am
FROM dbo.auftrag WHERE auftragsnummer LIKE N'TEST%';

ROLLBACK;