# Offline-Audit für Microsoft Defender Antivirus

Der Audit liest zwei lokale CSV-Dateien und gibt pro Server ein PowerShell-Objekt aus. Systemeinstellungen bleiben unverändert.

## Eingaben vorbereiten

- AD-Prüfkreis als UTF-8-CSV mit Header `DeviceId`. Nehmen Sie freigegebene, aktivierte Windows-Server auf.
- Normalisierter baramundi-Inventarexport als UTF-8-CSV mit Header `DeviceId,CollectedAtUtc,Mode,RealtimeEnabled,SignaturesUpdatedUtc`. Nutzen Sie in beiden Dateien denselben eindeutigen DNS-Namen. Doppelte Kennungen führen zum Abbruch. Die Spalten sind der lokale Importvertrag.
- Erheben Sie bei der freigegebenen Inventarisierung `AMRunningMode`, `RealTimeProtectionEnabled` und `AntivirusSignatureLastUpdated` aus `Get-MpComputerStatus`. Normalisieren Sie bekannte boolesche Werte zu `true` oder `false`. Verwenden Sie für beide Zeitfelder UTC im Format `yyyy-MM-ddTHH:mm:ssZ`. Lassen Sie unbekannte Werte leer. `CollectedAtUtc` bezeichnet den tatsächlichen Erfassungszeitpunkt.

## Beispiel

```powershell
.\Invoke-DefenderAudit.ps1 -ScopeCsv .\scope.example.txt -InventoryCsv .\inventory.example.txt -ConfigPath .\baseline.psd1 -AsOf '2026-12-18T12:00:00Z' |
    ConvertTo-Json
Invoke-Pester -Path . -Output Detailed
```

Ohne `-AsOf` gilt die aktuelle UTC-Zeit. Beide Prüfgrenzen liegen in der Beispielkonfiguration bei 24 Stunden. Das Signaturalter bezieht sich auf den Erfassungszeitpunkt. Bei frischem Inventar und Modus `Normal` werden Echtzeitschutz und Signaturalter einzeln ausgewiesen. `ReviewMode` erfordert einen Abgleich mit dem vorgesehenen Primärschutz. Für Geräte mit Drittanbieterschutz ist dessen eigener Statusnachweis erforderlich. Der Audit bildet Stichproben ab. Produktive Gerätekennungen und Berichte bleiben intern.

- [Microsoft Learn – Get-MpComputerStatus](https://learn.microsoft.com/en-us/powershell/module/defender/get-mpcomputerstatus?view=windowsserver2022-ps)
- [baramundi – Inventory](https://www.baramundi.com/produkte/inventory)
