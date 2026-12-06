# Zeitabgleich für Klinikserver

**Laut Anwendungslog war die Befundschnittstelle bereits gestört, bevor der zugehörige Fehler auf dem Server auftrat. Welche Uhr stimmt?**

Wenn Klinikserver voneinander abweichen, wird es schwer, Ereignisse aus mehreren Systemen in die richtige Reihenfolge zu bringen. In Active Directory kann eine zu große Zeitdifferenz außerdem Kerberos-Anmeldungen beeinträchtigen. Microsoft dokumentiert den Windows-Zeitdienst und die Synchronisierung über die Domänenhierarchie. Für den Klinikbetrieb lohnt sich daher ein eigener Messwert für die tatsächliche Abweichung.

1. **Den Prüfkreis aus dem lokalen AD ableiten.** Beginnen Sie mit den freigegebenen Windows-Servern eines klinischen Datenwegs, etwa vom Labor zum KIS. Legen Sie die Zeitreferenz, ihre Überwachung und die Verantwortung für Abweichungen fest.
2. **Abweichung messen und dokumentieren.** Erheben Sie mit einer freigegebenen baramundi-Inventarregel je Server einen normalisierten Messwert gegen die festgelegte Referenz. Microsoft dokumentiert dafür beispielsweise die Diagnose mit `w32tm /stripchart`. Halten Sie auch fest, wann die Erhebung stattgefunden hat und ob sie erfolgreich war.
3. **Datenlücken sichtbar halten.** Der begleitende PowerShell-Audit gleicht einen lokalen AD-Export mit den normalisierten Inventardaten ab. Sein Bericht zeigt Ausreißer, fehlende oder veraltete Messwerte und erfolglose Messungen. Die Beispielgrenze von einer Sekunde dient der Demonstration. Legen Sie die betriebliche Schwelle anhand der Anwendungen und ihrer Anforderungen fest.
4. **Ursachen prüfen und den Datenweg abnehmen.** Prüfen Sie bei wiederkehrenden Ausreißern die effektive Zeitquelle, die Richtlinie und bei VMs auch die Zeitintegration des Hypervisors. Nach einer freigegebenen Korrektur messen Sie erneut und vergleichen die Zeitstempel eines synthetischen Testvorgangs auf beiden Seiten der Schnittstelle.

**Für welchen klinischen Datenweg können Sie heute anhand aktueller Messwerte bestätigen, dass seine Server dieselbe Zeitbasis haben?**

#KrankenhausIT #ActiveDirectory #WindowsServer #Baramundi #Zeitsynchronisation #Hardening #PowerShell

## Quellen

- [Microsoft Learn – Windows Time Service](https://learn.microsoft.com/en-us/windows-server/networking/windows-time-service/windows-time-service)
- [Microsoft Learn – W32Time-Diagnose und Messung der Zeitabweichung](https://learn.microsoft.com/en-us/windows-server/networking/windows-time-service/windows-time-service-tools-and-settings)
- [Microsoft Learn – Zeittoleranz für Kerberos](https://learn.microsoft.com/en-us/windows/security/threat-protection/security-policy-settings/maximum-tolerance-for-computer-clock-synchronization)
- [baramundi – Inventory und Erkennungsregeln](https://www.baramundi.com/produkte/inventory)
