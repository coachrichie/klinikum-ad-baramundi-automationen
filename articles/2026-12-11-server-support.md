# Supportende für Klinikserver

**Der Schnittstellenserver überträgt jeden Morgen zuverlässig Laborbefunde. Für seine Migration gibt es noch kein Wartungsfenster.**

Microsoft führt den **12. Januar 2027** als Ende des erweiterten Supports für Windows Server 2016 in seiner Versionsübersicht. Für Klinikteams stellt sich damit eine konkrete Frage: Welche laufenden Dienste hängen noch von dieser Version ab, und wer kann ihre Ablösung abnehmen?

1. **Den Prüfkreis aus dem lokalen AD festlegen.** Exportieren Sie die freigegebenen aktiven Windows-Server. Gleichen Sie die Liste mit aktuellen Betriebssystemdaten aus baramundi Inventory ab. Normalisieren Sie Produkt und Edition anhand der erhobenen Daten. Klären Sie fehlende Inventareinträge und unbekannte Produktvarianten gezielt.
2. **Den Befund einem Versorgungsprozess zuordnen.** Hinterlegen Sie zu jedem betroffenen Server Anwendung, Verantwortliche und geplantes Wartungsfenster. Klären Sie beim Hersteller, welche Zielversion für die Fachanwendung freigegeben ist und welche Schnittstellen, Treiber und Agenten nach der Migration geprüft werden müssen.
3. **Übergang und Abnahme planen.** Prüfen Sie bei Verzögerungen, ob für Edition und Bereitstellung Extended Security Updates (ESU) infrage kommen. Bestätigen Sie den konkreten Abdeckungsstatus separat und setzen Sie einen Migrationstermin. Testen Sie nach der Umstellung den fachlichen Ablauf, etwa eine Befundübertragung mit synthetischen Testdaten.

Der begleitende PowerShell-Audit liest zwei lokale Exporte und meldet pro Server, wie viele Kalendertage laut gepflegtem Katalog bis zum Supportende verbleiben. Fehlende, alte und nicht zuordenbare Inventardaten erhalten eigene Statuswerte. ESU-Abdeckung und Patchstand werden separat geprüft.

**Für welchen Windows-Server Ihrer Klinik stehen Zielversion, Wartungsfenster und fachlicher Abnahmetest bereits fest?**

#KrankenhausIT #ActiveDirectory #WindowsServer #Baramundi #ITInfrastruktur #PatchManagement #PowerShell

## Quellen

- [Microsoft Learn – Windows Server Release Information](https://learn.microsoft.com/en-us/windows/release-health/windows-server-release-info)
- [Microsoft Lifecycle – Extended Security Updates](https://learn.microsoft.com/en-us/lifecycle/faq/extended-security-updates)
- [baramundi – Inventory](https://www.baramundi.com/produkte/inventory)
