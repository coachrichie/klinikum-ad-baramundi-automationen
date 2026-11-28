# Windows-Firewall im Klinikbetrieb

**Die Firewall-GPO ist verknüpft. Welcher Klinikserver hat trotzdem ein deaktiviertes Profil?**

Wenn ein Schnittstellenserver für Laborbefunde mehrere Netzanschlüsse hat, lohnt sich der Blick auf alle drei Windows-Firewallprofile: Domäne, Privat und Öffentlich. Microsoft empfiehlt, Windows Firewall aktiviert zu lassen. Mit `Get-NetFirewallProfile -PolicyStore ActiveStore` lässt sich am Server der aktuell wirksame Richtlinienstand je Profil abfragen.

So würde ich in einer Klinik vorgehen:

1. **Serverumfang festlegen.** Exportieren Sie die freigegebene Liste aktivierter Windows-Server aus dem lokalen AD. Ordnen Sie jedem Server einen technischen Verantwortlichen zu.
2. **Profilwerte inventarisieren.** Erfassen Sie den Aktivierungszustand der drei Profile über eine freigegebene baramundi-Inventarregel. Übernehmen Sie den Erfassungszeitpunkt pro Gerät und gleichen Sie die Ergebnisse über eindeutige DNS-Namen mit der Serverliste ab.
3. **Datenlücken und Abweichungen bearbeiten.** Ein deaktiviertes Profil verlangt eine Prüfung der wirksamen Richtlinie. Bei fehlenden, veralteten oder unklaren Inventardaten erneuern Sie zuerst die Erhebung.
4. **Klinische Verbindungen im Pilot prüfen.** Testen Sie eine freigegebene Richtlinienkorrektur zunächst mit repräsentativen Systemen. Prüfen Sie beispielsweise die Übermittlung eines Laborbefunds sowie Management- und Backup-Verbindungen. Halten Sie Rückfallweg und Verantwortliche fest und wiederholen Sie den Audit nach dem Pilot.

Die PowerShell-Auswertung arbeitet offline mit zwei normalisierten CSV-Exporten und liefert pro Server und Profil ein Ergebnisobjekt. Sie prüft den Aktivierungsstatus der Profile. Für die Bewertung einzelner Firewallregeln und klinisch erforderlicher Verbindungen braucht es einen gesonderten Test.

**Bei welchem Klinikserver würden Sie zuerst den wirksamen Profilstatus mit der vorgesehenen Richtlinie abgleichen?**

#KrankenhausIT #ActiveDirectory #WindowsServer #Baramundi #WindowsFirewall #Hardening #PowerShell

## Quellen

- [Microsoft Learn – Windows Firewall über die Kommandozeile verwalten](https://learn.microsoft.com/en-us/windows/security/operating-system-security/network-security/windows-firewall/configure-with-command-line)
- [Microsoft Learn – Get-NetFirewallProfile und ActiveStore](https://learn.microsoft.com/en-us/powershell/module/netsecurity/get-netfirewallprofile?view=windowsserver2025-ps)
- [baramundi – Inventory und benutzerdefinierte Erkennungsregeln](https://www.baramundi.com/produkte/inventory)
