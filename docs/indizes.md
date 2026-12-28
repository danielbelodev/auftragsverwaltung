# Indexvergleich

SQL Server legt für Fremdschlüssel keine Indizes an. Ohne eigenen Index liest er die ganze
Tabelle, auch wenn nur die Buchungen eines einzigen Auftrags gefragt sind.

Gemessen mit den Daten aus `seed.sql` und `seed_gross.sql`: rund 20.000 Aufträge,
38.000 Zeitbuchungen, 28.000 Entnahmen und 29.000 Lagerbewegungen. Ein logical read ist
eine gelesene Seite zu 8 KB.

| Abfrage | Tabelle | ohne Index | mit Index |
|---|---|---|---|
| Kalkulation eines Auftrags | zeitbuchung | 245 | 2 |
| | materialentnahme | 193 | 2 |
| Läuft noch eine Zeitbuchung? | zeitbuchung | 245 | 2 |
| Bestandsverlauf eines Artikels | lagerbewegung | 332 | 20 |

## Was sich im Ausführungsplan ändert

**Kalkulation und laufende Zeitbuchung:** Aus dem Clustered Index Scan wird ein Index Seek.
Die übrigen Spalten der Abfrage stehen per `INCLUDE` im Index, deshalb braucht es keinen
Key Lookup in die Tabelle.

**Bestandsverlauf:** Auch hier wird aus dem Scan ein Seek, und zusätzlich fällt der Sort weg.
Die Window Function braucht die Zeilen nach Zeitpunkt sortiert, und genau so liegen sie im Index.

## Was es kostet

Jeder Index muss bei jeder Buchung mitgepflegt werden und braucht Speicher. Deshalb gibt es nur
Indizes für Abfragen, die hier gemessen wurden, und nicht für jeden Fremdschlüssel.
Auswertungen über alle Aufträge lesen weiterhin alle Buchungen.

## Selbst messen

[index_vergleich.sql](../db/auswertungen/index_vergleich.sql) führt die Abfragen mit und ohne
Indizes aus. Wie man Skripte startet, steht in der [README](../README.md).
