# Offline-Audit für Zeitabweichungen

Der Audit liest zwei UTF-8-CSV-Dateien mit Komma als Trennzeichen und gibt ein PowerShell-Objekt pro Server im freigegebenen AD-Prüfkreis aus. Er arbeitet ohne Netzwerkzugriff und lässt die Zeitkonfiguration unangetastet.

## Eingaben vorbereiten

- Freigegebener lokaler AD-Export aktivierter Windows-Server mit Header `DeviceId`.
- Normalisierter baramundi-Inventarexport mit Header `DeviceId,CollectedAtUtc,OffsetMs`. Verwenden Sie in beiden Dateien denselben eindeutigen DNS-Namen je Gerät. Doppelte Kennungen führen zum Abbruch.
- Erfassen Sie über eine freigegebene Inventarregel den Offset gegen dieselbe überwachte Referenz. Microsoft dokumentiert `w32tm /stripchart` als Diagnoseverfahren. Wandeln Sie erfolgreiche Messungen in vorzeichenbehaftete ganzzahlige Millisekunden um und lassen Sie bei fehlgeschlagenen Messungen das Feld leer. Legen Sie Erfassungsverfahren und Aggregation mehrerer Stichproben einheitlich fest.
- Verwenden Sie für `CollectedAtUtc` den Erfassungszeitpunkt aus einer unabhängigen verlässlichen UTC-Zeitquelle im Format `yyyy-MM-ddTHH:mm:ssZ`. Die geprüfte Serveruhr allein eignet sich dafür bei einer möglichen Abweichung nicht. Die Spalten sind ein lokaler Importvertrag dieses Audits.

## Beispiel

```powershell
.\Invoke-TimeAudit.ps1 -ScopeCsv .\scope.example.txt -InventoryCsv .\inventory.example.txt -ConfigPath .\baseline.psd1 -AsOf '2026-12-04T12:00:00Z' |
    ConvertTo-Json
Invoke-Pester -Path . -Output Detailed
```

Im Echtbetrieb verwendet der Aufruf ohne `-AsOf` die UTC-Uhr des Audit-Rechners. Die Beispielkonfiguration bewertet Messungen bis 24 Stunden und absolute Abweichungen bis einschließlich 1000 ms. Beide Werte sind an die Anwendungen und den Erhebungsrhythmus anzupassen. Der Bericht liefert `WithinLimit`, `OutOfRange`, `UnknownOffset`, `Missing`, `Stale` oder `InvalidTime`. Eine Stichprobe bewertet die Differenz zur Referenz zum Messzeitpunkt. Für die Beurteilung der Zeitquelle und der dauerhaften Synchronisierung sind zusätzliche Prüfungen erforderlich. Produktive Gerätekennungen und Berichte bleiben intern.

- [Microsoft Learn – Windows Time Service Tools and Settings](https://learn.microsoft.com/en-us/windows-server/networking/windows-time-service/windows-time-service-tools-and-settings)
- [baramundi – Inventory](https://www.baramundi.com/produkte/inventory)
