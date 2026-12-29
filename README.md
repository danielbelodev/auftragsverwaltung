# Auftragsverwaltung

Eine Auftragsverwaltung für einen kleinen Servicebetrieb: Ein Kunde meldet ein Problem,
ein Techniker bucht Arbeitszeit und Ersatzteile, und am Ende steht die Kalkulation.

Der Schwerpunkt liegt auf der Datenbank. Sie soll selbst dafür sorgen, dass die Daten
stimmen, zum Beispiel dass der Lagerbestand nie negativ wird, auch wenn zwei Techniker
gleichzeitig das letzte Teil entnehmen. Eine Weboberfläche mit Angular ist geplant.

Das ist ein Lern- und Portfolio-Projekt, mit dem ich meine Kenntnisse in SQL Server, C#
und Angular vertiefe. Für den produktiven Einsatz ist es nicht gedacht.

**Status:** Datenbank fertig, Web API und Angular folgen, siehe [Checkliste](docs/checkliste.md)

## Stack
- SQL Server 2022 (Docker)
- Migrationen als SQL-Skripte mit DbUp (C#)
- Geplant: ASP.NET Core Web API, Angular

## Das Wichtigste zuerst
- [Entnahme-Prozedur](db/migrations/0007_material_entnehmen.sql): bucht Beleg, Lagerbewegung und
  Bestand in einer Transaktion. Der Test mit zwei parallelen Sessions
  ([A](db/tests/0007_parallel_a.sql), [B](db/tests/0007_parallel_b.sql)) zeigt, dass nur einer das letzte Teil bekommt.
- [Zeit buchen](db/migrations/0012_zeit_buchen.sql) und [Auftrag abschließen](db/migrations/0011_auftrag_abschliessen.sql):
  sperren denselben Auftrag, damit beim Abschließen keine Arbeitszeit verloren geht
- [Auswertungen](db/auswertungen) mit Window Functions: Umsatz, Top-Kunden, Technikerstunden, Bestandsverlauf
- [Indexvergleich](docs/indizes.md): 2 statt 245 gelesene Seiten für die Kalkulation eines Auftrags

## Datenmodell
![ERD](docs/erd.png)

Das ERD zeigt die Tabellen ohne die Historie der Stundensätze. Maßgeblich sind die Skripte in `db/migrations`.

## Schnellstart
Voraussetzungen: Docker mit Compose, .NET SDK 10 oder neuer und eine Bash
(unter Windows WSL). Alle Befehle im Hauptordner des Projekts ausführen.

**1. Passwort festlegen:** `.env.example` nach `.env` kopieren und an beiden Stellen dasselbe
Passwort eintragen (mindestens 8 Zeichen, Groß- und Kleinbuchstaben und Ziffern).

```bash
cp .env.example .env
```

**2. SQL Server starten** und etwa 30 Sekunden warten:

```bash
docker compose up -d
```

**3. Datenbank anlegen und Migrationen ausführen:**

```bash
MSSQL_CS=$(grep '^MSSQL_CS=' .env | cut -d= -f2-) dotnet run --project src/Migrator
```

**4. Hilfsfunktion für SQL-Skripte** anlegen. Sie gilt nur im aktuellen Terminal:

```bash
sql() {
  docker exec -i auftragsverwaltung-mssql bash -c '/opt/mssql-tools18/bin/sqlcmd -C -b -W \
    -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -d auftragsverwaltung -f 65001 -i /dev/stdin' < "$1"
}
```

**5. Beispieldaten laden:**

```bash
sql db/seed/seed.sql         # drei Aufträge zum Ausprobieren
sql db/seed/seed_gross.sql   # optional: 20.000 generierte Aufträge für die Auswertungen
```

**6. Auswertung ansehen:**

```bash
sql db/auswertungen/umsatz_pro_monat.sql
```

## Tests
Die Tests räumen ihre Daten selbst wieder auf. Ab 0007 melden sie jede Prüfung mit `OK` oder `FEHLER`:

```bash
sql db/tests/0012_zeit_buchen_test.sql
```

Die Tests 0002 bis 0006 prüfen Constraints. Dort sind Fehlermeldungen gewollt, was erwartet wird,
steht oben in der Datei. Für den Paralleltest braucht es zwei Terminals, in beiden mit der Funktion
aus Schritt 4. B muss innerhalb von 20 Sekunden nach A starten:

```bash
sql db/tests/0007_parallel_a.sql   # Terminal 1
sql db/tests/0007_parallel_b.sql   # Terminal 2
```

## Stoppen und zurücksetzen
```bash
docker compose down      # stoppt den Server, die Daten bleiben
docker compose down -v   # löscht auch alle Daten
```

## Dokumentation
- [Entscheidungen](docs/entscheidungen.md)
- [Konventionen](docs/konventionen.md)
- [Indexvergleich](docs/indizes.md)
- [Checkliste](docs/checkliste.md)
