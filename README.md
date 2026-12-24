# Auftragsverwaltung

Eine Auftragsverwaltung für einen kleinen Servicebetrieb: Ein Kunde meldet ein Problem,
ein Techniker bucht Arbeitszeit und Ersatzteile, und am Ende steht die Kalkulation.

Der Schwerpunkt liegt auf der Datenbank. Sie soll selbst dafür sorgen, dass die Daten
stimmen, zum Beispiel dass der Lagerbestand nie negativ wird, auch wenn zwei Techniker
gleichzeitig das letzte Teil entnehmen. Eine Weboberfläche mit Angular ist geplant.

Das ist ein Lern- und Portfolio-Projekt, mit dem ich meine Kenntnisse in SQL Server, C#
und Angular vertiefe. Für den produktiven Einsatz ist es nicht gedacht.

**Status:** in Arbeit, siehe [Checkliste](docs/checkliste.md)

## Stack
- SQL Server 2022 (Docker)
- Migrationen als SQL-Skripte mit DbUp (C#)
- Geplant: ASP.NET Core Web API, Angular

## Datenmodell
![ERD](docs/erd.png)

Das ERD zeigt das geplante Modell. Maßgeblich sind die Skripte in `db/migrations`.

## Schnellstart
Voraussetzungen: Docker mit Compose, .NET SDK 10 oder neuer

1. `.env.example` nach `.env` kopieren und an beiden Stellen dasselbe Passwort eintragen
   (mindestens 8 Zeichen, Groß- und Kleinbuchstaben und Ziffern)
2. `docker compose up -d` ausführen und etwa 30 Sekunden warten
3. Migrationen ausführen:

```bash
MSSQL_CS=$(grep '^MSSQL_CS=' .env | cut -d= -f2-) dotnet run --project src/Migrator
```

## Dokumentation
- [Entscheidungen](docs/entscheidungen.md)
- [Konventionen](docs/konventionen.md)