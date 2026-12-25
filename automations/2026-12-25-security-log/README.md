# Offline-Audit der Windows-Sicherheitsprotokollgröße

Der Audit liest lokale CSV-Eingaben und gibt pro freigegebenem Server ein strukturiertes PowerShell-Objekt aus.

## Eingaben vorbereiten

- AD-Export aktivierter Windows-Server im freigegebenen Prüfkreis als UTF-8-CSV mit Header `DeviceId`.
- Normalisierter baramundi-Inventarexport als UTF-8-CSV mit Header `DeviceId,CollectedAtUtc,MaximumSizeBytes`. Beide Dateien verwenden denselben eindeutigen DNS-Namen je Gerät. Doppelte Kennungen führen zum Abbruch.
- Erfassen Sie über eine freigegebene Inventarisierung die Eigenschaft `MaximumSizeInBytes` aus `Get-WinEvent -ListLog Security -ErrorAction Stop`. Übernehmen Sie diese als ganze Bytezahl ohne Tausendertrennzeichen. Lassen Sie bei fehlgeschlagener Erhebung das Feld leer. Verwenden Sie für `CollectedAtUtc` den Erfassungszeitpunkt im Format `yyyy-MM-ddTHH:mm:ssZ`. Das CSV-Schema ist der lokale Importvertrag.

## Beispiel

```powershell
.\Invoke-SecurityLogAudit.ps1 -ScopeCsv .\scope.example.txt -InventoryCsv .\inventory.example.txt -ConfigPath .\baseline.psd1 -AsOf '2026-12-25T12:00:00Z' |
    ConvertTo-Json
Invoke-Pester -Path . -Output Detailed
```

Ohne `-AsOf` gilt die aktuelle UTC-Zeit. Die Beispielkonfiguration nutzt 64 MiB Kapazität und 24 Stunden maximales Inventaralter. Legen Sie die Zielgröße anhand von Ereignisrate, gewünschtem Zeitfenster und Speicherreserve fest. `MeetsCapacityTarget` bestätigt den Größenvergleich zum Erfassungszeitpunkt. Für die tatsächliche Historie prüfen Sie Ereignisaufkommen, Protokollmodus und zentrale Weiterleitung separat. Produktive Gerätekennungen und Berichte bleiben intern.

- [Microsoft Learn – Get-WinEvent](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent)
- [baramundi – Inventory](https://www.baramundi.com/produkte/inventory)
