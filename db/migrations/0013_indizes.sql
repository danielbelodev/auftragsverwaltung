-- SQL Server legt für Fremdschlüssel keine Indizes an.
-- Messwerte vorher und nachher: docs/indizes.md

-- Kalkulation eines Auftrags und Prüfung auf laufende Zeitbuchungen
CREATE INDEX IX_zeitbuchung_auftrag_id
    ON dbo.zeitbuchung (auftrag_id)
    INCLUDE (beginn, ende, stundensatz, verrechenbar);

-- Kalkulation eines Auftrags
CREATE INDEX IX_materialentnahme_auftrag_id
    ON dbo.materialentnahme (auftrag_id)
    INCLUDE (menge, einzelpreis);

-- Bestandsverlauf eines Artikels, schon nach Zeit sortiert
CREATE INDEX IX_lagerbewegung_artikel_id_lagerort_id_zeitpunkt
    ON dbo.lagerbewegung (artikel_id, lagerort_id, zeitpunkt)
    INCLUDE (menge, bewegungsart);
