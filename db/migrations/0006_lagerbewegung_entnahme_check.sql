-- Eine ENTNAHME braucht immer einen Beleg und muss den Bestand verringern.
-- Lesart: "keine Entnahme ODER Beleg und negative Menge passen"
ALTER TABLE dbo.lagerbewegung
    ADD CONSTRAINT CK_lagerbewegung_entnahme_mit_beleg
    CHECK (bewegungsart <> N'ENTNAHME' OR (materialentnahme_id IS NOT NULL AND menge < 0));
