# PdfCraft Scanner

Windows-Ausgabe von [PdfCraft](https://github.com/storytold/pdfcraft) mit Scanner-Erweiterung und signierten Updates.

Die Ausgabe **0.23.2.1 auf Herstellergrundlage 0.23.2** ist verfügbar: **[Windows-x64-Setup herunterladen](https://github.com/LyriC-spec/PdfCraft-Scanner/releases/download/scanner-v0.23.2.1/PdfCraft-Scanner-0.23.2.1-Setup.exe)** · [Release und Hinweise](https://github.com/LyriC-spec/PdfCraft-Scanner/releases/tag/scanner-v0.23.2.1).

Nach der Installation im Startmenü **PdfCraft Scanner** öffnen. Weitere freigegebene Scanner-Ausgaben erscheinen unter **Hilfe → Nach Updates suchen**. Ältere Ausgaben ohne eigenen Updater brauchen einmal dieses Setup.

Für **0.23.2.1** bestanden 117 gezielte Windows-Tests, vier Freigabe-/Quellbindungs-Tests und die unabhängige Prüfung aller 39 Paketdateien. Der separate Windows-Durchlauf bestätigte Signatur, Installation, Warten auf das Programmende, Update, Neustart und datenbewahrende Deinstallation. Zusätzlich zur synthetischen Revision wurde das tatsächlich veröffentlichte **0.18.2.3-Setup mit seinem ursprünglichen Updater** aktualisiert; vorhandene Einstellungen blieben erhalten und wurden in das neue Format übernommen. Der öffentliche Installer wurde vollständig heruntergeladen und mit Clientprüfer, OpenSSL und SHA-256 kontrolliert. Belege: [Build und Tests](https://github.com/LyriC-spec/PdfCraft-Scanner/actions/runs/50556364783), [Windows-Abnahme und Veröffentlichung](https://github.com/LyriC-spec/PdfCraft-Scanner/actions/runs/50572338176).

## Scanner-Funktionen

- WIA und isolierte 32-/64-Bit-TWAIN-Helfer.
- DPI, Farbmodus, Papierformat, Flachbett, Einzug und Duplex.
- Weitere Seiten oder Scanstapel sammeln und an eine PDF anhängen.
- Papierstatus vor jedem automatischen Scan prüfen: belegter Einzug oder Flachbett bei leerem Einzug.
- Fertige Seiten bei einem späteren Übertragungsfehler erhalten.

**0.23.2.1** übernimmt den offiziellen Herstellerstand **PdfCraft 0.23.2** samt neuer Dialogoberfläche. Die Scanner- und Update-Dialoge verwenden deren DialogHost und gemeinsame Bedienelemente. Der heutige Hersteller-Hauptzweig wird nicht ungeprüft übernommen.

Frühere physische Prüfungen am Brother MFC-L2960DW LAN betrafen WIA/TWAIN-Einzug, TWAIN-Duplex und TWAIN-Automatik bei leerem Einzug. Sie sind keine erneute Gerätequalifikation der 0.23.2-Portierung. WIA-Duplex, reale 64-Bit-TWAIN-Geräte und automatische Wahl eines gefüllten Einzugs sind nicht physisch qualifiziert. Der Brother-TWAIN-Treiber lieferte trotz A4-Anforderung etwa 204 × 291 mm.

## Quellcode und automatische Builds

upstream.json nennt unveränderliche Hersteller-, Übersetzungs- und Schriftartenstände. python scripts/materialize.py holt diese Stände, prüft die Patch-Prüfsummen und wendet die veröffentlichten Quelländerungen aus patches/ an. Damit sind die lokalen Änderungen überprüfbar; Herstellerquellen und große Binärdateien werden nicht als zweite Kopie gespeichert.

GitHub Actions baut und testet Windows-App, CLI und beide TWAIN-Helfer. Das Setup wird unabhängig entpackt und jede Paketdatei geprüft. Builds werden zunächst als sieben Tage verfügbare Arbeitsartefakte abgelegt. Neue offizielle Herstellerversionen werden täglich erkannt und als Integrationsaufgabe gemeldet; sie werden nicht ungeprüft übernommen.

## Updates und Freigabe

Der Client prüft eine feste GitHub-Releasequelle und den eingebetteten öffentlichen Ed25519-Schlüssel. Repository, Release-Tag, Dateiname, numerische Version, Größe und SHA-256 müssen passen. Unsichere Dokumentänderungen und unfertige Scans verhindern das Beenden für ein Update.

Ein geprüfter Build wird durch sein außerhalb von GitHub signiertes Manifest freigegeben. Die Veröffentlichung prüft das signierte Paket erneut und testet den Installationshelfer unter Windows. Erst danach wird das Paket als neueste stabile Ausgabe angeboten. Der private Signierschlüssel liegt weder im Repository noch in GitHub Actions. Ein Updatesignatur-Schlüssel ist keine Windows-Authenticode-Herausgebersignatur.

## Herkunft und Lizenz

MIT OR Apache-2.0. Die Scanner-Integration baut auf PdfCraft PR #359 und dem MIT/Apache-lizenzierten Moroz-Froze/pdfcraft-Stand 8b5ff207723f7d33e2a5729e1699ef6953aaecf1 auf. Die Herkunft bleibt in den Quell-READMEs und Notices erhalten. ArtCraft-Markenbilder sind in unseren materialisierten modifizierten Builds entfernt. Es werden keine Adobe-Assets, privaten Scans, Anwendungsdaten oder Zugangsdaten veröffentlicht.

Die lokale Zustimmung zur isolierten nativen TWAIN-Anbindung ist keine Behauptung einer Freigabe durch die Maintainer des Originalprojekts.

