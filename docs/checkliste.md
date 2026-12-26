# Checkliste

Eine Tabelle ist fertig, wenn der Migrator durchläuft, die Constraints
mit einem Fehlerfall getestet sind und alles committet ist.

## Schema

### 0001 Kunde
- [x] kunde

### 0002 Stammdaten
- [x] mitarbeiter
- [x] artikel
- [x] lagerort
- [x] taetigkeitsart
- [x] auftrag_status (inkl. 4 Startwerte)

### 0003 Auftrag
- [x] auftrag

### 0004 Buchungen
- [x] zeitbuchung
- [x] materialentnahme

### 0005 Lager
- [x] lagerbestand
- [x] lagerbewegung

### 0006 Entnahme-Check
- [x] Entnahme nur mit Beleg und negativer Menge

## Datenbanklogik
- [x] Seed-Daten
- [ ] Temporal Table für taetigkeitsart
- [x] Entnahme-Prozedur
- [x] Entnahme mit zwei parallelen Sessions getestet
- [ ] Kalkulations-View
- [ ] Auswertungen mit Window Functions
- [ ] Indizes mit Ausführungsplan-Vergleich

## API und Frontend
- [ ] Web API
- [ ] Angular

## Doku
- [ ] README mit getestetem Schnellstart
- [x] ERD aktuell (PNG und DBML)
- [x] entscheidungen.md
- [x] konventionen.md