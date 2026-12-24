# Konventionen

## Namen
- Tabellen und Spalten: snake_case, Singular, deutsch, ohne Umlaute und ß
- Primärschlüssel: `<tabelle>_id` (Ausnahme: `auftrag_status.status_code`)
- Fremdschlüssel heißen wie der Schlüssel, auf den sie zeigen
- Tabellen immer mit Schema ansprechen: `dbo.kunde`

## Constraints
Immer selbst benennen:
- `PK_<tabelle>`
- `FK_<tabelle>_<zieltabelle>`
- `UQ_<tabelle>_<spalten>`
- `CK_<tabelle>_<regel>`
- `DF_<tabelle>_<spalte>`
- `IX_<tabelle>_<spalten>`

## Datentypen
- Geld: `decimal(19,4)`
- Mengen: `decimal(12,3)`
- Text: `nvarchar(n)`, immer mit Länge
- Zeitpunkte: `datetime2`, in UTC
- Flags: `bit NOT NULL` mit Default

## Migrationen
- Dateiname: `0001_beschreibung.sql`, fortlaufend nummeriert
- Committete Skripte werden nicht mehr geändert oder umbenannt
- Testdaten gehören nicht in `db/migrations`