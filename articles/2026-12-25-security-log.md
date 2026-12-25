# Sicherheitsprotokolle auf Klinikservern

**Am Montag untersucht die IT eine verdächtige Anmeldung vom Freitag. Auf dem betroffenen Server reichen die lokalen Sicherheitsereignisse nur bis Sonntag zurück.**

Wie lange das Windows-Sicherheitsprotokoll zurückreicht, hängt von der konfigurierten Kapazität, dem Ereignisaufkommen und dem Verhalten bei vollem Protokoll ab. Im Modus `Circular` können ältere Ereignisse überschrieben werden. Ein Server mit vielen Anmeldungen kann deshalb deutlich weniger Historie vorhalten als ein anderer Server mit derselben Größenbegrenzung.

1. **Den Prüfkreis aus dem lokalen AD festlegen.** Beginnen Sie mit freigegebenen Windows-Servern eines klinischen Datenwegs. Beziehen Sie relevante Domänencontroller ein. Halten Sie je Serverrolle fest, welches lokale Zeitfenster bei einer Störung der zentralen Sammlung benötigt wird.
2. **Die wirksame Kapazität erfassen.** Übernehmen Sie aus der freigegebenen baramundi-Inventarisierung den Erfassungszeitpunkt und `MaximumSizeInBytes` aus `Get-WinEvent -ListLog Security`. Der lesende PowerShell-Audit gleicht diese Metadaten mit dem AD-Export ab. Er meldet Werte unter dem konfigurierten Ziel sowie fehlende oder veraltete Erhebungen.
3. **Das tatsächliche Zeitfenster messen.** Prüfen Sie auf repräsentativen Systemen, bis wann die lokalen Ereignisse zurückreichen und wie sich das Fenster unter Spitzenlast verändert. Berücksichtigen Sie den Protokollmodus und prüfen Sie die zentrale Weiterleitung bei einer simulierten Unterbrechung in einer freigegebenen Testumgebung.
4. **Richtlinienänderungen pilotieren.** Prüfen Sie die Speicherreserve und das Verhalten bei vollem Protokoll, bevor Sie die Größenbegrenzung ändern. Erheben Sie nach dem Pilot erneut die wirksame Größe und messen Sie, ob das benötigte Zeitfenster erreicht wird.

**Für welchen klinischen Dienst wissen Sie heute, wie weit die Sicherheitsprotokolle an einem besonders ereignisreichen Tag zurückreichen?**

#KrankenhausIT #WindowsServer #ActiveDirectory #Baramundi #Protokollierung #Hardening #PowerShell

## Quellen

- [Microsoft Learn – Get-WinEvent und Protokollkonfiguration](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent)
- [Microsoft Learn – Windows-Richtlinien für Ereignisprotokolle](https://learn.microsoft.com/en-gb/windows/client-management/mdm/policy-csp-admx-eventlog)
- [baramundi – Inventory und Erkennungsregeln](https://www.baramundi.com/produkte/inventory)
