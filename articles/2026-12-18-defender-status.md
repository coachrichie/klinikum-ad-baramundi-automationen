# Virenschutz auf Klinikservern

**Der Laborserver ist erreichbar und das Monitoring meldet grünen Betrieb. Wann wurde sein Virenschutz zuletzt überprüft?**

Für Windows-Server mit Microsoft Defender Antivirus als Primärschutz helfen drei Messwerte: Betriebsmodus, Echtzeitschutz und Zeitpunkt des letzten Signaturupdates. Microsoft dokumentiert diese Felder in `Get-MpComputerStatus`. Im passiven Modus übernimmt Defender Antivirus laut Microsoft nicht die Rolle des primären Virenschutzes. In diesem Fall braucht die Klinik einen Nachweis des vorgesehenen Primärprodukts.

1. **Den Prüfkreis aus dem lokalen AD ableiten.** Beginnen Sie mit freigegebenen Windows-Servern eines klinischen Datenwegs, etwa der Laboranbindung. Halten Sie je Server fest, welches Produkt den Primärschutz übernimmt und wer Abweichungen bearbeitet.
2. **Den Ist-Zustand über baramundi erfassen.** Übernehmen Sie aus der freigegebenen Inventarisierung Betriebsmodus, Echtzeitschutz, Signaturzeitpunkt und Erfassungszeitpunkt. Der begleitende PowerShell-Audit gleicht die normalisierten Daten mit dem AD-Export ab. Die Beispielkonfiguration verwendet 24 Stunden als Prüfgrenze für Inventar und Signaturen.
3. **Den Befund bis zur Ursache verfolgen.** Prüfen Sie bei alten Signaturen den Updateweg und bei deaktiviertem Echtzeitschutz die wirksame Richtlinie sowie genehmigte Wartungsfenster. Fehlt der Inventareintrag oder ist er veraltet, klären Sie zuerst, ob der Server in der Erhebung erfasst wurde.
4. **Eine Korrektur fachlich abnehmen.** Stimmen Sie Änderungen mit dem Anwendungsverantwortlichen ab. Erheben Sie danach den Schutzstatus erneut und testen Sie den klinischen Ablauf mit synthetischen Daten.

**Für welchen klinischen Dienst können Sie heute anhand aktueller Inventardaten belegen, dass sein vorgesehener Virenschutz aktiv ist?**

#KrankenhausIT #WindowsServer #ActiveDirectory #Baramundi #MicrosoftDefender #Hardening #PowerShell

## Quellen

- [Microsoft Learn – Get-MpComputerStatus](https://learn.microsoft.com/en-us/powershell/module/defender/get-mpcomputerstatus?view=windowsserver2022-ps)
- [Microsoft Learn – Microsoft Defender Antivirus und Betriebsmodi](https://learn.microsoft.com/en-us/defender-endpoint/microsoft-defender-antivirus-windows)
- [baramundi – Inventory und Erkennungsregeln](https://www.baramundi.com/produkte/inventory)
