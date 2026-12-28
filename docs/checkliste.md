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
- [x] Temporal Table für taetigkeitsart
- [x] Entnahme-Prozedur
- [x] Entnahme mit zwei parallelen Sessions getestet
- [x] Kalkulations-View
- [x] Auftrag abschließen per Prozedur
- [x] Zeit buchen und beenden per Prozedur
- [x] Generierte Daten für Auswertungen
- [x] Auswertungen mit Window Functions
- [x] Indizes mit Ausführungsplan-Vergleich

## API und Frontend
- [ ] Eigener Datenbank-User statt sa (nur EXECUTE und SELECT)
- [ ] Web API
- [ ] Angular

## Doku
- [x] README mit getestetem Schnellstart
- [x] ERD aktuell (PNG und DBML)
- [x] entscheidungen.md
- [x] konventionen.md