# Mein KI-Wissen

Ein GitHub-Pages-kompatibles Wissensarchiv mit Supabase-Backend. **Keine Demo-Daten, kein KI-API-Anschluss.** Die Oberfläche ist auf Deutsch, Inhalte können Deutsch, Indonesisch oder Englisch sein.

## Einrichtung (in dieser Reihenfolge)

1. Erstelle ein Supabase-Projekt in deiner eigenen, für diese Daten freigegebenen Umgebung.
2. Öffne **SQL Editor**, kopiere `sql/schema.sql` hinein und führe es aus. Das Skript erstellt Tabellen, Indizes, RLS und die Publish/Unpublish-Funktionen.
3. Unter **Authentication > Users** lege deinen einzigen Eigentümer-Benutzer an (z. B. über Invite/Add User). Kopiere seine **User UID**. Deaktiviere offene Registrierung in den Auth-Einstellungen, sofern du keine weiteren Benutzer zulassen möchtest.
4. Führe im SQL Editor aus: `insert into public.owners(user_id) values ('DEINE-USER-UUID');` Ersetze den Platzhalter durch die echte UUID. Ohne diesen Schritt kann niemand private Daten bearbeiten.
5. Öffne **Project Settings / Connect / API** (Bezeichnung kann variieren). Kopiere **Project URL** und **publishable key** (oder den für Browser vorgesehenen `anon`-Key) nach `js/config.js`. **Nie** `service_role` oder Secret Key verwenden.
6. Lege auf GitHub ein **neues** Repository an, z. B. `mein-ki-wissen`. Lade den Inhalt dieses Ordners hoch, sodass `index.html` im Repository-Stamm liegt.
7. In **Settings > Pages**: `Deploy from a branch`, Branch `main`, Ordner `/ (root)` auswählen und speichern. Warte auf die Pages-Adresse.
8. Öffne die Pages-Adresse. Gehe auf **Anmelden**, gib deine Supabase-Auth-Zugangsdaten ein. Prüfe, ob der Badge **Eigentümer** erscheint.
9. Erstelle einen privaten Testeintrag und veröffentliche ihn erst nach dem Transfer-Preview. Öffne die Website in einem privaten Browserfenster und prüfe, dass nur die veröffentlichte Transfer-Version sichtbar ist.
10. Teste zusätzlich als anonymer Nutzer per Supabase REST/API, dass `knowledge_entries`, `categories` und `owners` keine privaten Daten zurückgeben.

> GitHub Pages ist öffentlich. Auch dein Repository kann öffentlich sein. Lege **niemals vertrauliche Unternehmensdaten, Passwörter oder geheime Schlüssel** in Dateien oder in ein externes Supabase-Projekt. Prüfe die Unternehmensrichtlinien vor dem Einsatz mit Kollegen.

## Täglicher Workflow

- **Wissen hinzufügen:** Anmelden → `Wissen hinzufügen` → Titel, Kategorie, persönliche Blöcke und optional Transfer-Blöcke eingeben → Speichern. Standard: Entwurf.
- **Mit Copilot:** Lass Copilot ein JSON im Format von `examples/copilot-knowledge.json` erstellen → `JSON importieren` → Einfügen → Prüfen → Duplikat-Strategie wählen → Bestätigen.
- **Veröffentlichen:** Wissensbibliothek → Eintrag öffnen → Transfer-Erklärung bearbeiten → `Freigabe prüfen` → Vorschau → `Jetzt veröffentlichen`. Nur die öffentlichen Snapshot-Felder werden geteilt. Später kann die Veröffentlichung zurückgenommen werden.
- **Backup:** Einstellungen → `Alle Daten exportieren`. Bewahre Backups geschützt auf, denn sie enthalten persönliche Notizen.

## JSON-Schema Version 1

Top-Level: `{ "version": 1, "entries": [ ... ] }`.

Ein Eintrag benötigt `title` (Text). Optional: `summary`, `category` (Name, automatisch anhand getrimmter und kleingeschriebener Schreibweise abgeglichen), `subcategory`, `language` (`de`, `id`, `en`), `tags` (Textliste), `blocks` (Blockliste), `personal_notes`, `transfer_summary`, `transfer_blocks` (Blockliste), `sources` (Liste), `learning_status` (`Neu`, `In Bearbeitung`, `Verstanden`, `Vertieft`), `favorite` (Boolean). **Importiert wird immer als privater Entwurf.**

Blocktypen:
- `paragraph`, `heading`, `info`, `warning`: `{ "type": "paragraph", "text": "..." }`
- `list`, `checklist`: `{ "type": "list", "items": ["A", "B"] }`
- `code`: `{ "type": "code", "code": "..." }`
- `table`: `{ "type": "table", "headers": ["A", "B"], "rows": [["1", "2"]] }`
- `image`, `link`: `{ "type": "link", "text": "Dokumentation", "url": "<scrubbed-url-domain>..." }`

## Architektur und Sicherheit

- Private Tabelle `knowledge_entries` enthält persönliche Blöcke und Notizen. RLS erlaubt nur dem explizit in `owners` eingetragenen Nutzer Zugriff.
- Öffentliche Tabelle `published_knowledge` enthält **nur** freigegebene Felder, die die geschützte Funktion `publish_entry` aus `transfer_summary` und `transfer_blocks` kopiert. Keine privaten Joins in öffentlichen Queries.
- Eine Änderung an bereits veröffentlichten privaten Daten wird **nicht automatisch** öffentlich. Für die neue öffentliche Fassung erneut `Veröffentlichung zurücknehmen` und danach `Freigabe prüfen`/veröffentlichen.
- Alle dynamischen Texte werden HTML-escaped; Links/Bilder erlauben nur HTTP(S). Der Client nutzt den öffentlichen Publishable Key, RLS ist die Zugriffskontrolle.
- Bei Änderung der Datenbankstruktur müssen SQL-Migrationen versioniert und vorab gesichert werden.

## Grenzen dieser ersten Version

- Die Oberfläche lädt bis zu **1000** private und **500** öffentliche Einträge auf einmal. Für größere Bibliotheken serverseitige Pagination nachrüsten.
- Export aller Einträge funktioniert; ausgewählte Exporte und vollständiges Wiederherstellen von Beziehungen/Kategorien aus Backups sind noch nicht umgesetzt.
- Der Import erkennt Duplikate anhand normalisierter Titel, nicht semantisch. Ein Batch ist nicht atomar; bei einem Fehler können vorherige Einträge bereits gespeichert sein.
- Das Importformat akzeptiert `sources`, aber die UI hat noch keinen separaten Quelleneditor. `related_ids` werden bei Import nicht wiederhergestellt.
- Öffentliche Lesemodus-Ansicht und Sprachpräferenz sind noch nicht separat implementiert.
- Keine automatische KI, keine kollaborativen Konten, keine Uploads von Dateien, keine Versionierung oder automatisches Autosave.
- Authentifizierung, SQL-RLS, echte CRUD-Aufrufe und GitHub-Deployment **müssen nach Konfiguration live getestet werden**. Diese Auslieferung ist noch nicht mit deinem Supabase-Projekt verbunden.

## Checkliste vor öffentlichem Einsatz

- [ ] SQL ohne Fehler ausgeführt
- [ ] Eigentümer-UID eingetragen
- [ ] Login / Logout getestet
- [ ] Create / Edit / Delete getestet
- [ ] Kategorien und Unterkategorien getestet
- [ ] JSON-Vorschau, ungültiges JSON, Duplikate getestet
- [ ] Private Notizen in anonymen REST-Queries nicht sichtbar
- [ ] Veröffentlichte Transferdaten anonym sichtbar
- [ ] Entpublizieren entfernt Snapshot
- [ ] Mobile Layout und Tastaturbedienung geprüft
- [ ] Keine vertraulichen Daten enthalten
