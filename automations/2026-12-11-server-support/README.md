# Offline-Audit für das Windows-Server-Supportende

Der Audit liest lokale UTF-8-CSV-Dateien. Er gibt PowerShell-Objekte pro Server aus und benötigt keinen Netzwerk- oder Schreibzugriff auf AD, baramundi oder die Server.

## Eingaben und Verantwortlichkeiten

- AD-Export mit Header `DeviceId`. Nehmen Sie freigegebene, aktivierte Windows-Server in den Prüfkreis auf.
- Normalisierter baramundi-Inventarexport mit Header `DeviceId,CollectedOn,ProductKey`. Verwenden Sie in beiden Exporten denselben eindeutigen DNS-Namen. Doppelte Kennungen führen zum Abbruch. `CollectedOn` ist der tatsächliche UTC-Erhebungstag im Format `yyyy-MM-dd`.
- Ordnen Sie die erhobene Betriebssystemversion und Edition einem kontrollierten Produktschlüssel zu. Für Windows Server 2016 Standard verwendet das Beispiel `server-2016-standard`. Unklare Daten bleiben leer. Die CSV-Spalten definieren den lokalen Importvertrag dieses Audits.
- Pflegen Sie die Termine anhand der Microsoft-Primärquellen in `baseline.psd1`. Das Beispiel katalogisiert nur Windows Server 2016 Standard und nutzt 90 Kalendertage Vorwarnzeit sowie sieben Tage maximale Inventaralterung.

## Beispiel

```powershell
.\Invoke-SupportAudit.ps1 -ScopeCsv .\scope.example.txt -InventoryCsv .\inventory.example.txt -ConfigPath .\baseline.psd1 -AsOf '2026-12-11' |
    ConvertTo-Json
Invoke-Pester -Path . -Output Detailed
```

Ohne `-AsOf` gilt das aktuelle UTC-Kalenderdatum. Die Auswertung nennt am erfassten Enddatum `SupportEndsToday` und danach `ExtendedSupportEnded`. Sie prüft Kalendertage, keine Uhrzeiten. `OutsideWarningWindow` gibt nur Auskunft über das Warnfenster des katalogisierten Termins. ESU, Sicherheitsupdate-Stand und Herstellersupport von Klinikanwendungen sind gesondert zu prüfen. Produktive Gerätekennungen und Berichte bleiben intern.

- [Microsoft Learn – Windows Server Release Information](https://learn.microsoft.com/en-us/windows/release-health/windows-server-release-info)
- [baramundi – Inventory](https://www.baramundi.com/produkte/inventory)
