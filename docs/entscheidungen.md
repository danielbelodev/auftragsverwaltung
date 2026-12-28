# Entscheidungen

Hier steht, warum das Projekt so gebaut ist, wie es gebaut ist. Einträge werden nummeriert und nicht umgeschrieben. Ändert sich etwas, kommt ein neuer Eintrag mit "ersetzt 00X".

## 001 – SQL-Skripte mit DbUp statt EF Core Migrations
*2026-12-11 · betrifft: db/migrations, src/Migrator*

**Entscheidung:** Das Schema entsteht aus handgeschriebenen, nummerierten `.sql`-Skripten, die DbUp der Reihe nach ausführt. EF Core wird nicht für Migrationen verwendet.

**Warum:**
- Der Schwerpunkt liegt auf SQL. Prozeduren und Views müsste ich auch in EF Core als SQL schreiben, nur eingepackt in C#-Strings.
- Das Repo zeigt lesbare, kommentierte DDL statt generiertem Code.
- Ich sehe und bestimme jede Anweisung, die auf der Datenbank läuft.

**Verworfen:** EF Core Migrations. Sie können Tabellen, Indizes, CHECKs und Temporal Tables aus C#-Klassen erzeugen, das Schema wäre dann aber über C#-Code verteilt statt direkt als SQL lesbar.

## 002 – Preise und Stundensatz als Snapshot in der Buchungszeile
*2026-12-11 · betrifft: zeitbuchung.stundensatz, materialentnahme.einzelpreis*

**Entscheidung:** Beim Buchen werden Stundensatz bzw. Einzelpreis in die Zeile kopiert. Es gibt keinen Fremdschlüssel auf den aktuellen Preis.

**Warum:**
- Eine abgeschlossene Abrechnung darf sich nicht ändern, wenn später Preise angepasst werden.
- Die Historie der Stundensätze (`taetigkeitsart_historie`) dient der Nachvollziehbarkeit, nicht der Kalkulation.  

**Verworfen:** Live-Referenz auf den aktuellen Preis. Alte Aufträge würden rückwirkend teurer oder billiger.

## 003 – Lagerbestand als materialisierte Menge
*2026-12-11 · betrifft: lagerbestand*

**Entscheidung:** Der Bestand steht pro (artikel_id, lagerort_id) in einer eigenen Zeile mit `CHECK (menge >= 0)` und `UNIQUE (artikel_id, lagerort_id)`.

**Warum:**
- Ein CHECK kann keine Summe über eine andere Tabelle auswerten, `SUM(lagerbewegung.menge) >= 0` ist also nicht möglich.
- Der UNIQUE macht die Zeile eindeutig adressierbar, das braucht die Sperrlogik (UPDLOCK/HOLDLOCK) der Entnahme-Prozedur.  

**Verworfen:** Bestand nur als Summe der Bewegungen berechnen. Dann gäbe es keinen Constraint gegen negative Bestände und keine Zeile zum Sperren.

## 004 – Lagerbewegung als Journal, Materialentnahme als Beleg
*2026-12-11 · betrifft: lagerbewegung, materialentnahme*

**Entscheidung:** `materialentnahme` ist der auftragsbezogene Beleg mit Preis. `lagerbewegung` ist das Journal mit vorzeichenbehafteten Mengen. Die Bewegung verweist optional auf ihre Entnahme (`materialentnahme_id`, nullable).

**Warum:**
- Bestand ändert sich auch ohne Auftrag: Zugang, Retoure, Inventur, Umlagerung, Bruch.
- `SUM(lagerbewegung.menge)` muss dem Wert in `lagerbestand` entsprechen. So lässt sich der Bestand jederzeit prüfen.
- Eine Entnahme schreibt in einer Transaktion in alle drei Tabellen.  

**Verworfen:** Eine einzige Tabelle. Sie bräuchte Spalten, die mal Pflicht und mal verboten sind (Auftrag, Preis).

## 005 – Soft Delete bei Stammdaten
*2026-12-11 · betrifft: kunde, artikel, mitarbeiter, taetigkeitsart*

**Entscheidung:** Statt zu löschen, wird `aktiv = 0` gesetzt. Das Flag filtert nur Auswahllisten, nie Auswertungen oder Historie.

**Warum:** Historische Aufträge hängen per Fremdschlüssel an diesen Daten und müssen in Zukunft dieselbe Zahl liefern.  

**Verworfen:** `DELETE`. Der Fremdschlüssel verhindert es, und eine Kaskade würde Abrechnungen zerstören.

## 006 – Kein direkter Fremdschlüssel von Buchungen auf den Kunden
*2026-12-11 · betrifft: zeitbuchung, materialentnahme*

**Entscheidung:** Der Kunde hängt nur am Auftrag. Buchungen erreichen ihn über `auftrag_id`.

**Warum:** Ein zweiter Weg zur selben Information könnte sich irgendwann widersprechen.

## 007 – Stundensatz hängt an der Tätigkeitsart
*2026-12-11 · betrifft: taetigkeitsart, zeitbuchung*

**Entscheidung:** Der Satz liegt in `taetigkeitsart` (Temporal Table). Die Zeitbuchung verweist auf die Tätigkeitsart und kopiert den Satz zusätzlich als Snapshot (siehe 002).

**Warum:**
- Der Kunde zahlt für die Leistung (Montage, Anfahrt, Beratung), nicht für die Person.
- Am Mitarbeiter würde dieselbe Anfahrt je nach Techniker unterschiedlich viel kosten.  

**Verworfen:**
- Satz am Mitarbeiter: fachlich schief, und eine Gehaltsänderung würde zur Preisänderung.
- Matrix Mitarbeiter × Tätigkeitsart: flexibler, aber eine Extra-Tabelle samt Fallback-Logik ohne Anwendungsfall im Projekt.

## 008 – Lookup-Tabelle oder CHECK
*2026-12-11 · betrifft: auftrag_status, lagerbewegung.bewegungsart*

**Entscheidung:** Werte, die fest im SQL-Code stehen, bekommen einen CHECK (`bewegungsart`). Werte mit Zusatzinfos oder Anzeige im Frontend bekommen eine Lookup-Tabelle (`auftrag_status`). Deren Primärschlüssel ist ein sprechender Code, kein IDENTITY.

**Warum:**
- `ENTNAHME` steht fest in der Entnahme-Prozedur und in einem CHECK. Eine neue Art bedeutet meist ohnehin neuen Code und eine Migration.
- Der Status braucht Bezeichnung, Sortierung und `ist_abgeschlossen` und landet im Dropdown.
- Mit Codes wie `'offen'` steht in Views und Prozeduren etwas Lesbares statt `status_id = 3`.  

**Verworfen:** Überall dieselbe Lösung. Für `bewegungsart` wäre die Lookup-Tabelle Flexibilität ohne Gegenwert, für den Status wäre der CHECK zu knapp.

## 009 – Scope-Grenzen
*2026-12-11*

**Entscheidung:** Keine Seriennummernverwaltung (Artikel sind mengengeführt), Arbeitsstunden sind kein Artikel, Mengen sind `decimal(12,3)`, damit auch Meter oder Liter möglich sind. Der Auftrag hat keinen Status "zugewiesen" und deshalb keine `mitarbeiter_id`.

**Warum:** Das hält die Kalkulations-View und die Entnahme-Prozedur überschaubar. Wer gearbeitet hat, steht in den Zeitbuchungen.

## 010 – Auftrag hat eine ID und eine Auftragsnummer
*2026-12-24 · betrifft: auftrag*

**Entscheidung:** `auftrag_id` ist der technische Schlüssel, `auftragsnummer` die Nummer für den Kunden. Sie ist mit UNIQUE abgesichert.  

**Warum:**
- Andere Tabellen verweisen auf die ID. Ändert sich das Format der Auftragsnummer, bleiben diese Verweise gültig.  
- Der Kunde bekommt eine lesbare Nummer wie „2026-0042“ statt einer internen ID.

**Verworfen:** Nur die Auftragsnummer als Schlüssel. Jede Änderung daran würde alle verknüpften Tabellen betreffen.  

## 011 – Jede Entnahme braucht einen Beleg
*2026-12-26 · betrifft: lagerbewegung*

**Entscheidung:** Bei `ENTNAHME` muss `materialentnahme_id` gefüllt und `menge` negativ sein. Ein CHECK erzwingt das.

**Warum:** Sonst könnte Material verschwinden, ohne dass es einem Auftrag verrechnet wird.

**Verworfen:** Nur in der Prozedur prüfen. Ein direktes INSERT würde die Regel umgehen.

## 012 – Entnahme als Stored Procedure mit UPDLOCK
*2026-12-26 · betrifft: material_entnehmen*

**Entscheidung:** Entnahmen laufen über `dbo.material_entnehmen`. Sie sperrt die Bestandszeile und schreibt Beleg, Bewegung und Bestand in einer Transaktion. Auf abgeschlossene Aufträge und inaktive Artikel wird nicht gebucht.

**Warum:**  
- Wollen zwei Techniker gleichzeitig das letzte Teil, wartet der zweite und bekommt eine klare Meldung.
- Der Preis kommt aus `artikel` und kann nicht falsch übergeben werden.  

**Verworfen:**  
- Logik in C#: Andere Zugriffe auf die Datenbank könnten sie umgehen.
- Ein einzelnes `UPDATE ... WHERE menge >= @menge`: kürzer und auch sicher, unterscheidet aber nicht zwischen „kein Bestand“ und „zu wenig“.

## 013 – Gerundet wird erst in der Summe
*2026-12-28 · betrifft: auftrag_kalkulation*

**Entscheidung:** Zeit- und Materialkosten werden pro Auftrag exakt summiert und dann je einmal auf Cent gerundet.

**Warum:** Drei Buchungen zu 20 Minuten sind eine Stunde und müssen bei 85 € auch 85,00 € kosten.

**Verworfen:** Jede Buchung einzeln runden. Dann wären es 3 × 28,33 € = 84,99 €.

## 014 – Aufträge werden über eine Prozedur abgeschlossen
*2026-12-28 · betrifft: auftrag_abschliessen, auftrag.beendet_am*

**Entscheidung:** `dbo.auftrag_abschliessen` setzt Status und Enddatum immer zusammen, auch beim Stornieren. Läuft noch eine Zeitbuchung, wird der Auftrag nicht abgeschlossen.

**Warum:**
- Vorher konnte ein Auftrag abgeschlossen sein, ohne dass ein Enddatum gesetzt war.
- Die Kalkulation zählt nur beendete Zeitbuchungen. Bei einer laufenden würde die Arbeitszeit auf der Rechnung fehlen.

**Verworfen:** Ein CHECK auf `auftrag`. Er sieht `ist_abgeschlossen` in `auftrag_status` nicht, die Statuscodes müssten also doppelt gepflegt werden.

**Grenze:** Ein direktes `UPDATE` kann die Prozedur noch umgehen. Das ändert sich mit einem eigenen Datenbank-User für die API, der nur `EXECUTE` und `SELECT` darf.

## 015 – Zeit wird wie Material über Prozeduren gebucht
*2026-12-28 · betrifft: zeit_buchen, zeit_beenden*

**Entscheidung:** `dbo.zeit_buchen` prüft den Auftrag und holt den Stundensatz aus `taetigkeitsart`. `dbo.zeit_beenden` beendet eine laufende Buchung.

**Warum:**
- Für Zeit gelten dieselben Regeln wie für Material (siehe 012): nichts auf abgeschlossene Aufträge, kein Preis vom Aufrufer.
- `zeit_buchen` sperrt den Auftrag mit UPDLOCK, genau wie `auftrag_abschliessen`. So wartet einer auf den anderen, und beim Abschließen kann keine laufende Buchung dazwischenkommen.

**Verworfen:** Nur HOLDLOCK wie bei der Entnahme. Eine solche Lesesperre ist mit UPDLOCK verträglich, zwischen Prüfung und Abschluss könnte also noch eine Buchung entstehen.

## 016 – Entnahmen lassen sich nicht stornieren
*2026-12-28 · betrifft: materialentnahme, auftrag_kalkulation*

**Entscheidung:** Es gibt keine Prozedur, die eine falsche Entnahme rückgängig macht. Das ist eine Scope-Grenze wie in 009.

**Warum:** Ein sauberes Storno braucht einen Gegenbeleg, eine Rückbuchung ins Lager und eine Kalkulation, die beides verrechnet. Für das Ziel des Projekts bringt das wenig Neues.

**Folge:** Eine falsche Entnahme bleibt in der Kalkulation. Eine `RETOURE` im Journal korrigiert nur das Lager, nicht den Betrag für den Kunden.

## 017 – Indizes nur für gemessene Abfragen
*2026-12-28 · betrifft: zeitbuchung, materialentnahme, lagerbewegung*

**Entscheidung:** Drei Indizes mit INCLUDE-Spalten, für die Kalkulation eines Auftrags und den Bestandsverlauf. Die Messwerte stehen in [indizes.md](indizes.md).

**Warum:** Die Kalkulation eines Auftrags liest damit 2 statt 245 Seiten aus `zeitbuchung`.

**Verworfen:** Ein Index auf jeden Fremdschlüssel. Jeder Index macht das Buchen etwas langsamer, ohne Abfrage dahinter lohnt sich das nicht.
