# Windows-Firewallprofile im Klinikbetrieb

Der Offline-Audit bewertet den gemeldeten Aktivierungsstatus der Profile Domain, Private und Public für Windows-Server im freigegebenen AD-Umfang. Er liest zwei lokale CSV-Dateien und gibt PowerShell-Objekte aus. Für GPO, Firewall und baramundi sind keine Schreibzugriffe erforderlich.

## Daten vorbereiten

Beide Dateien sind UTF-8, kommagetrennt und verwenden dieselben eindeutigen DNS-Namen als `DeviceId`. Doppelte Kennungen führen zum Abbruch. Die Beispieldaten sind synthetisch.

- AD-Umfang mit Header `DeviceId`. Übernehmen Sie ausschließlich freigegebene, aktivierte Windows-Server aus dem lokalen AD.
- baramundi-Inventardaten mit Header `DeviceId,CollectedAtUtc,DomainEnabled,PrivateEnabled,PublicEnabled`. Erfassen Sie auf dem jeweiligen Server über eine freigegebene benutzerdefinierte Inventarregel die Werte `Name` und `Enabled` aus `Get-NetFirewallProfile -PolicyStore ActiveStore -ErrorAction Stop`. Überführen Sie die exportierten Inventardaten in das hier dokumentierte Schema. Als Zeitstempel verwenden Sie die tatsächliche UTC-Erfassung je Gerät im Format `yyyy-MM-ddTHH:mm:ssZ`. Nur ausdrückliche Werte `true` und `false` werden bewertet. Unklare oder nicht erhobene Profilwerte bleiben leer oder werden als `unknown` erfasst. Das Schema ist das Eingabeformat dieses Audits.

## Lokal ausführen

```powershell
.\Invoke-FirewallAudit.ps1 -ScopeCsv .\scope.example.txt -InventoryCsv .\inventory.example.txt -ConfigPath .\baseline.psd1 -AsOf '2026-11-27T12:00:00Z' |
    ConvertTo-Json
Invoke-Pester -Path . -Output Detailed
```

Für reale Daten verwenden Sie die aktuelle Uhrzeit als Standard, indem Sie `-AsOf` weglassen. Die maximale Datenalterung beträgt standardmäßig 48 Stunden. Der Bericht führt je Server und Profil einen Status: `Enabled`, `Disabled`, `Unknown`, `Missing`, `Stale` oder `InvalidTime`. Ein Aktivierungswert allein bewertet weder Regeln noch Erreichbarkeit noch die Wirksamkeit einer externen Firewall. Geben Sie produktive Inventare und Berichte nur intern frei.

Quellen: [Microsoft Learn – ActiveStore und Firewallprofile](https://learn.microsoft.com/en-us/powershell/module/netsecurity/get-netfirewallprofile?view=windowsserver2025-ps), [baramundi – Inventory](https://www.baramundi.com/produkte/inventory).
