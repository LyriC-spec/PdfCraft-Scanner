# Scanner-Ausgaben veröffentlichen

Build und Installation sind getrennt: GitHub baut automatisch; ein fertiges Paket wird erst nach Prüfung seines genauen Inhalts signiert und veröffentlicht. Der private Signierschlüssel bleibt auf einem vertrauenswürdigen Signierhost außerhalb von GitHub.

1. Änderungen an den öffentlichen Quellpatches prüfen und die vierteilige Scanner-Version in upstream.json erhöhen. Den Herstellerstand nur nach bewusster Integration ändern. Aktuell ist die Grundlage 0.18.2; Aufgabe 1 verfolgt die Integration von 0.23.2.
2. Einen erfolgreichen Main-Build des Workflows „Build and test Scanner“ abwarten. Er muss Windows und Web bestehen. Der Build legt das Artefakt scanner-package sieben Tage lang ab. Manifest, vollständiges Setup und unabhängige Archivprüfung gehören zu genau diesem Build; Paketbytes später nicht austauschen.
3. Das Manifest auf dem Signierhost mit dem zur App gehörenden privaten Schlüssel signieren: scanner-release KEY.pem MANIFEST.json OUTPUT.json. Das Werkzeug verweigert einen unpassenden Schlüssel oder eine falsche Paketadresse. Niemals einen Schlüssel in das Repository, Chat, Build-Logs oder Workflow-Eingaben kopieren.
4. Zwei Dateien gemeinsam in einem Commit unter releases/ hinzufügen: VERSION.json enthält den signierten Umschlag; publish.json enthält genau die Felder version (vierstellige Zeichenfolge), run_id (positive Ganzzahl) und source_commit (die 40-stellige Commitkennung des erfolgreichen Builds). Keine separaten Zwischencommits erzeugen.
5. Der Veröffentlichungsworkflow prüft die Identität und den Erfolg des angegebenen Main-Builds, lädt dessen Artefakt und baut den Signaturprüfer unabhängig vom heruntergeladenen Paket. Danach prüft er Signatur, exakte Version, Paketgröße und SHA-256. Der Windows-Test führt Installation, Warten auf einen eigenen Testprozess, Setup, Neustart und eine datenbewahrende Deinstallation aus. Die Vorgängerversion ist dabei eine synthetische Revision; das ersetzt keinen Gerätetest mit einem echten alten Programmstand.
6. Erst nach bestandener Windows-Abnahme wird eine zunächst vollständige Entwurfsveröffentlichung als neueste stabile Ausgabe sichtbar. Veröffentlicht werden das Setup und latest.json. Bereits veröffentlichte Versionsnummern sind unveränderlich; Korrekturen bekommen eine höhere Nummer.

## Wechsel von der alten Updatequelle

Die erste GitHub-fähige Ausgabe ist als 0.18.2.3 vorgesehen. Eine vorhandene Installation braucht dieses Paket, bevor ihr alter Download-Dienst entfallen kann. Die Umstellung kann über den bisherigen Kanal oder einmalig durch das neue Setup erfolgen. Erst nach bestätigter installierter Version und erfolgreicher öffentlicher Updateprüfung den alten Dienst zurückbauen. Gemeinsame Zertifikate, Schlüssel und private Anwendungsdaten bleiben erhalten.

## Was automatisch geschieht

Quelländerungen starten Builds und Tests. Offizielle Hersteller-Releases werden täglich geprüft und als Integrationsaufgabe gemeldet. Ein Konflikt oder ungeprüfter Herstellerstand wird nicht stillschweigend in eine Scanner-Ausgabe übernommen. Nach der signierten Freigabe läuft die Veröffentlichung automatisch; die installierte App bietet die neue Ausgabe über „Hilfe → Nach Updates suchen“ an.

## Build-Stand und Freigabe-Tag

Der Release-Tag zeigt auf den aktuellen geprüften Freigabe-Commit auf main. Der tatsächlich kompilierte Produktstand steht weiterhin in publish.json, den Release-Notizen und BUILD-INFO.json. Der Publisher prüft, dass dazwischen nur Freigabedateien, Veröffentlichungstests und Dokumentation geändert wurden. Änderungen an Produktpatches, festgelegten Build-Eingängen oder Paketvorlagen verlangen einen neuen erfolgreichen Build. Dadurch kann das normale kurzlebige GitHub-Token die aktuelle Freigabe veröffentlichen, ohne zusätzliche Workflow-Schreibrechte zu erhalten.
