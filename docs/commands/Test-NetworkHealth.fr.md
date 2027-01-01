# Test-NetworkHealth

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](Test-NetworkHealth.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](Test-NetworkHealth.md)

Teste le réseau de l'ordinateur local couche par couche et indique où il s'arrête : lien, adresse IP, passerelle, Internet, DNS ou port du service. Un objet avec l'état de chaque étape et un diagnostic à copier dans le billet. En lecture seule, sans droits d'administrateur.

Elle automatise la méthode ascendante du [runbook de dépannage réseau](https://github.com/Bazeeza/Technical-Runbooks/blob/main/04-Network-Troubleshooting/README.fr.md) : une couche ne peut fonctionner que si les couches en dessous fonctionnent, donc la première couche qui échoue est celle où se trouve la panne.

> [!NOTE]
> **Points clés**
>
> - En lecture seule, sans droits d'administrateur ; elle teste seulement l'ordinateur local.
> - Six étapes dans l'ordre : lien, adresse IP, passerelle, Internet, DNS et port TCP ; chacune est `Pass`, `Fail`, `Warning` ou `Skipped`.
> - Retourne un objet `HelpdeskToolkit.NetworkHealth` ; `FailedStep` et `Diagnosis` nomment la première couche en échec et ce qu'elle signifie.
> - Tous les paramètres sont facultatifs : `-TargetHost` et `-Port` (par défaut `443`) choisissent le service testé à l'étape 6.

## Syntaxe

```powershell
Test-NetworkHealth [-InterfaceAlias <String>] [-PublicAddress <String>] [-DnsName <String>]
    [-TargetHost <String>] [-Port <Int32>] [-TimeoutMilliseconds <Int32>] [<CommonParameters>]
```

| Paramètre | Type | Par défaut | Description |
|---|---|---|---|
| `-InterfaceAlias` | `String` | carte de la meilleure route par défaut | Carte à tester, telle qu'affichée par `Get-NetAdapter` (`Ethernet`, `Wi-Fi`). Sans route par défaut : la première carte connectée. |
| `-PublicAddress` | `String` | `1.1.1.1` | Adresse IP publique pinguée à l'étape 4. Doit être une adresse IP : cette étape teste le routage **sans** DNS. |
| `-DnsName` | `String` | `www.microsoft.com` | Nom résolu à l'étape 5. |
| `-TargetHost` | `String` | valeur de `-DnsName` | Nom d'hôte ou adresse IP du service testé à l'étape 6. |
| `-Port` | `Int32` | `443` | Port TCP testé à l'étape 6 (1 à 65535). |
| `-TimeoutMilliseconds` | `Int32` | `1000` | Attente maximale de chaque ping et de la connexion TCP (100 à 10000). |

L'aide complète est aussi disponible dans PowerShell : `Get-Help Test-NetworkHealth -Full`.

## Les six étapes

| Étape | Test | Source | Échoue quand |
|---|---|---|---|
| 1 Lien (Link) | La carte est `Up` | `Get-NetAdapter` | Câble débranché, Wi-Fi déconnecté, carte désactivée ou absente |
| 2 Adresse IP (IP address) | Une adresse IPv4 qui n'est pas APIPA | `Get-NetIPAddress` | Aucune adresse, ou seulement `169.254.x.x` : aucun serveur DHCP n'a répondu |
| 3 Passerelle (Gateway) | La passerelle par défaut répond au ping | `Get-NetRoute`, écho ICMP | Aucune route par défaut, ou aucune réponse de la passerelle |
| 4 Internet | Une adresse IP publique répond au ping | Écho ICMP | Routeur, pare-feu ou fournisseur Internet |
| 5 DNS | Le nom se résout par les serveurs DNS configurés | `Get-DnsClientServerAddress`, `Resolve-DnsName -DnsOnly` | Aucun serveur DNS, ou aucune adresse dans la réponse |
| 6 Port | Une connexion TCP s'ouvre vers le service | Connexion TCP avec délai d'expiration | Pare-feu, proxy ou serveur en panne |

```mermaid
flowchart TD
    L{"Étape 1<br/>carte Up ?"} -->|"Non"| L1["Couche physique :<br/>câble, port, Wi-Fi, pilote"]
    L -->|"Oui"| A{"Étape 2<br/>IPv4 valide ?"}
    A -->|"169.254.x.x ou aucune"| A1["DHCP ou configuration IP"]
    A -->|"Oui"| G{"Étape 3<br/>la passerelle répond ?"}
    G -->|"Non"| G1["Réseau local :<br/>VLAN, port du commutateur, passerelle"]
    G -->|"Oui"| I{"Étape 4<br/>l'IP publique répond ?"}
    I -->|"Non"| I1["Routage ou accès Internet"]
    I -->|"Oui"| D{"Étape 5<br/>nom résolu ?"}
    D -->|"Non"| D1["Problème DNS"]
    D -->|"Oui"| P{"Étape 6<br/>port TCP ouvert ?"}
    P -->|"Non"| P1["Pare-feu, proxy<br/>ou serveur en panne"]
    P -->|"Oui"| OK["Réseau sain :<br/>examiner l'application"]

    classDef test fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef fault fill:#070d1c,stroke:#ffb454,color:#ffffff
    classDef ok fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class L,A,G,I,D,P test
    class L1,A1,G1,I1,D1,P1 fault
    class OK ok
```

### État d'une étape

| État | Signification |
|---|---|
| `Pass` | La couche fonctionne. |
| `Fail` | La couche ne fonctionne pas. Le premier `Fail` donne `FailedStep` et `Diagnosis`. |
| `Warning` | Un ping n'est pas revenu, mais un test de niveau supérieur a prouvé que le trafic passe : la passerelle ou un pare-feu bloque le ping volontairement. À l'étape 5, le nom a été résolu, mais au moins un serveur DNS de la carte ne répond pas ; `Detail` le nomme. Pas compté comme un échec. |
| `Skipped` | Une couche inférieure rend le test inutile : pas de lien, pas d'adresse valide, ou un nom impossible à résoudre alors que le DNS échoue. L'étape 3 est aussi ignorée quand la route par défaut n'a pas de prochain saut (`0.0.0.0`), comme avec certaines connexions VPN : il n'y a aucune passerelle à pinguer, et ce n'est pas une panne. |

Contrairement au schéma de décision ci-dessus, les étapes 3 à 6 s'exécutent toutes dès que l'ordinateur a une adresse valide. Une passerelle qui ignore le ping est courante : s'arrêter à l'étape 3 cacherait une connexion Internet fonctionnelle. La commande exécute tous les tests, puis transforme le ping échoué en `Warning` quand l'étape 4 ou l'étape 6 a réussi.

### Quand l'étape 5 échoue

| Le diagnostic commence par | Ce qui s'est passé | Quoi faire |
|---|---|---|
| `Name problem` | Le serveur a répondu, et il dit que le nom n'existe pas | Vérifier l'orthographe ; pour un nom interne, connecter le VPN ou utiliser le serveur DNS interne |
| `DNS problem` | Aucun serveur configuré, aucune réponse, ou une réponse sans adresse IP | Comparer avec `nslookup <name> 1.1.1.1`, puis escalader le serveur DNS configuré |

## Sortie

Nom du type : `HelpdeskToolkit.NetworkHealth`.

| Propriété | Type | Signification |
|---|---|---|
| `ComputerName` | String | Nom de l'ordinateur local |
| `InterfaceAlias`, `InterfaceDescription` | String | Carte testée |
| `LinkSpeed` | String | Vitesse négociée, par exemple `1 Gbps`. Une carte gigabit à `100 Mbps` signifie souvent une paire de câble endommagée. |
| `MacAddress` | String | Adresse physique de la carte |
| `IPv4Address`, `PrefixLength` | String, Int32 | Adresse de la carte ; une adresse APIPA est affichée quand c'est la seule |
| `AddressSource` | String | `Dhcp`, `Manual` (statique) ou `WellKnown` (APIPA) |
| `DefaultGateway` | String | Prochain saut de la route par défaut de la carte ; vide quand il n'y a pas de route par défaut, ou quand elle n'a pas de prochain saut |
| `DnsServers` | String[] | Serveurs DNS IPv4 configurés sur la carte |
| `Healthy` | Boolean | `True` quand aucune étape n'a échoué (avertissements permis) |
| `FailedStep` | String | Nom de la première étape qui a échoué, vide quand tout va bien |
| `Diagnosis` | String | Ce que signifie l'échec et quoi faire ensuite ; sans échec, les étapes en avertissement à lire d'abord |
| `Checks` | Object[] | Six objets `HelpdeskToolkit.NetworkHealth.Check` : `Step`, `Name`, `Status`, `Detail`, `Diagnosis` |
| `CollectedAt` | DateTime | Heure du test |

### Affichage par défaut

La console affiche `InterfaceAlias`, `LinkSpeed`, `IPv4Address`, `DefaultGateway`, `DnsServers`, `Healthy`, `FailedStep`, `Diagnosis` et `Checks`. Toutes les propriétés restent sur l'objet (`Select-Object *`). Exemple avec des valeurs **fictives** (adresses de documentation), sur un réseau dont la passerelle bloque le ping :

```text
PS> Test-NetworkHealth | Select-Object -ExpandProperty Checks

Step Name       Status  Detail
---- ----       ------  ------
   1 Link       Pass    Ethernet is Up at 1 Gbps.
   2 IP address Pass    192.0.2.25/24 (Dhcp).
   3 Gateway    Warning 192.0.2.1 did not answer ping (TimedOut). Traffic still goes through it: the gateway probably blocks ping.
   4 Internet   Pass    1.1.1.1 answered in 3 ms.
   5 DNS        Pass    www.microsoft.com resolved to 192.0.2.80.
   6 Port       Pass    www.microsoft.com:443 answered in 12 ms.
```

## Exemples

```powershell
# Full check of the adapter in use, up to HTTPS on www.microsoft.com
Test-NetworkHealth

# The six steps as a table
Test-NetworkHealth | Select-Object -ExpandProperty Checks

# One line for the ticket when something fails
$health = Test-NetworkHealth
if (-not $health.Healthy) { "$($health.FailedStep): $($health.Diagnosis)" }

# Internal site through the VPN or the internal DNS
Test-NetworkHealth -DnsName 'intranet.corp.example.com' -TargetHost 'intranet.corp.example.com'

# Network printer on its raw printing port
Test-NetworkHealth -TargetHost 'print01.corp.example.com' -Port 9100

# Test the Wi-Fi adapter while the cable is still plugged in
Test-NetworkHealth -InterfaceAlias 'Wi-Fi'
```

> [!IMPORTANT]
> Avec `-InterfaceAlias`, le lien, l'adresse et la passerelle sont ceux de la carte nommée. Windows envoie quand même les étapes 4 et 6 par la meilleure route par défaut, généralement le câble. Quand cette route appartient à une autre carte, ces deux étapes sont au mieux un `Warning`, `Detail` nomme la carte réellement utilisée, et une passerelle muette reste un `Fail`. Pour un test complet du Wi-Fi, débranchez le câble et relancez la commande.

Ports utiles pour `-Port` : `443` HTTPS · `80` HTTP · `445` SMB (partages de fichiers) · `3389` RDP · `9100` et `631` impression (brute et IPP) · `5060` SIP sur TCP. Un test TCP ne peut pas tester les services UDP comme les requêtes DNS ou l'audio de la VoIP.

## Choix de conception

| Choix | Pourquoi |
|---|---|
| Classe .NET `Ping` au lieu de `Test-Connection` | `Test-Connection` a changé ses paramètres et sa sortie dans PowerShell 7. La classe .NET donne le même résultat en 5.1 et en 7, avec un délai d'expiration par réponse. |
| Connexion TCP avec délai d'expiration au lieu de `Test-NetConnection -Port` | `Test-NetConnection` pingue aussi l'hôte et peut attendre environ 20 secondes avant de signaler un port filtré. La commande répond en environ une seconde par test. |
| `Resolve-DnsName -DnsOnly` | Seul le protocole DNS est utilisé, pas LLMNR ni NetBIOS : un nom résolu « par hasard » sur le réseau local ne cache donc pas une panne DNS. |
| Chaque serveur DNS est interrogé directement une fois le nom résolu | Un nom résolu peut cacher un premier serveur mort : tout fonctionne, mais chaque nouveau nom s'ouvre lentement. La fonction d'aide privée `Test-DnsServer` compte toute réponse DNS comme une réponse, même « le nom n'existe pas ». Un serveur muet ajoute plusieurs secondes au test, car `Resolve-DnsName` attend avant d'abandonner ; les serveurs qui répondent n'ajoutent presque rien. |
| Les échecs de ping deviennent un `Warning` quand le trafic passe | Beaucoup de passerelles et de pare-feu bloquent l'ICMP volontairement. Le test TCP prouve le chemin. |
| Ordinateur local seulement | La question est « **cet** ordinateur peut-il joindre le réseau ? ». Depuis un autre ordinateur, le test mesurerait le réseau du technicien. Sur un ordinateur distant, exécutez-la par `Invoke-Command` après avoir copié le module. |
| Aucune réparation | La commande ne renouvelle pas le bail, ne vide pas le cache DNS et ne réinitialise pas la pile : ces actions viennent après le diagnostic (voir le runbook, section *Réparation rapide*). |

> [!NOTE]
> Le résultat contient de vraies adresses de l'ordinateur (IP, passerelle, DNS, MAC). Retirez-les avant de coller la sortie dans un endroit public, comme dans les exemples de cette page, qui n'utilisent que les plages de documentation `192.0.2.0/24` (RFC 5737) et `00-00-5E-00-53-xx` (RFC 7042).

## Tests

[`Tests/Public/Test-NetworkHealth.Tests.ps1`](../../Tests/Public/Test-NetworkHealth.Tests.ps1) simule les commandes réseau avec un poste fictif : réseau sain, meilleure route par défaut, carte nommée avec et sans cette route, carte débranchée ou désactivée, aucune carte, APIPA, aucune adresse, passerelle ou Internet qui ignore le ping, panne DNS, un nom qui n'existe pas, un ou tous les serveurs DNS muets, aucun serveur DNS, port fermé, et les paramètres passés à chaque test. Les fonctions d'aide privées `Test-IcmpEcho` et `Test-TcpPort` sont testées uniquement sur l'adresse de bouclage.

---

**Référence :** [Get-NetAdapter](https://learn.microsoft.com/en-us/powershell/module/netadapter/get-netadapter) · [Get-NetIPAddress](https://learn.microsoft.com/en-us/powershell/module/nettcpip/get-netipaddress) · [Get-NetRoute](https://learn.microsoft.com/en-us/powershell/module/nettcpip/get-netroute) · [Resolve-DnsName](https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname) · [Test-NetConnection](https://learn.microsoft.com/en-us/powershell/module/nettcpip/test-netconnection) · [Classe Ping (.NET)](https://learn.microsoft.com/en-us/dotnet/api/system.net.networkinformation.ping) · [Classe TcpClient (.NET)](https://learn.microsoft.com/en-us/dotnet/api/system.net.sockets.tcpclient) · [RFC 3927 : adresses IPv4 de lien local (APIPA)](https://www.rfc-editor.org/rfc/rfc3927) · [RFC 5737 : adresses IPv4 de documentation](https://www.rfc-editor.org/rfc/rfc5737)

---

[← Précédent : Get-SystemReport](Get-SystemReport.fr.md) · [Sommaire](../../README.fr.md#commandes) · [Suivant : Get-InstalledSoftware →](Get-InstalledSoftware.fr.md)
