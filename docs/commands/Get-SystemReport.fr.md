# Get-SystemReport

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](Get-SystemReport.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](Get-SystemReport.md)

Recueille les informations système demandées au début d'un billet : version de Windows, matériel, numéro de série, mémoire, disques et temps depuis le dernier démarrage. Un objet par ordinateur, en lecture seule, sans droits d'administrateur sur l'ordinateur local.

> [!NOTE]
> **Points clés**
>
> - En lecture seule, sans droits d'administrateur sur l'ordinateur local.
> - Un seul paramètre, `-ComputerName` (par défaut : l'ordinateur local), avec entrée du pipeline ; les ordinateurs distants sont interrogés par WinRM.
> - Retourne un objet `HelpdeskToolkit.SystemReport` par ordinateur, lu avec `Get-CimInstance`.
> - Un ordinateur injoignable produit une erreur non bloquante et les autres ordinateurs sont quand même signalés.

## Syntaxe

```powershell
Get-SystemReport [[-ComputerName] <String[]>] [<CommonParameters>]
```

| Paramètre | Type | Par défaut | Description |
|---|---|---|---|
| `-ComputerName` | `String[]` | ordinateur local | Ordinateurs à interroger. Accepte l'entrée du pipeline par valeur et depuis une propriété `ComputerName` ou `Name`. Alias : `CN`, `Name`. `.`, `localhost` et le nom local sont interrogés sans WinRM. |

L'aide complète est aussi disponible dans PowerShell : `Get-Help Get-SystemReport -Full`.

## D'où viennent les données

```mermaid
flowchart LR
    CMD["Get-SystemReport"] --> OS["Win32_OperatingSystem<br/>édition, build, mémoire, dernier démarrage"]
    CMD --> CS["Win32_ComputerSystem<br/>fabricant, modèle, mémoire"]
    CMD --> BIOS["Win32_BIOS<br/>numéro de série, micrologiciel"]
    CMD --> CPU["Win32_Processor<br/>nom, cœurs, threads"]
    CMD --> LD["Win32_LogicalDisk<br/>DriveType 3, disques fixes"]
    OS --> R["HelpdeskToolkit.SystemReport"]
    CS --> R
    BIOS --> R
    CPU --> R
    LD --> R

    classDef cmd fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef cim fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef out fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class CMD cmd
    class OS,CS,BIOS,CPU,LD cim
    class R out
```

La commande utilise `Get-CimInstance` et non `Get-WmiObject` : les cmdlets WMI n'existent pas dans PowerShell 7, et CIM utilise WinRM pour les ordinateurs distants au lieu de DCOM.

## Sortie

Nom du type : `HelpdeskToolkit.SystemReport`.

| Propriété | Type | Source et signification |
|---|---|---|
| `ComputerName` | String | Nom déclaré par l'ordinateur lui-même |
| `Manufacturer`, `Model` | String | `Win32_ComputerSystem` |
| `SerialNumber` | String | `Win32_BIOS.SerialNumber`, sans espaces superflus ; vide quand le micrologiciel n'en a pas (fréquent sur les machines virtuelles) ou contient seulement un texte de remplissage comme `To be filled by O.E.M.`, `Default string` ou des zéros, qui donnerait le même numéro à plusieurs ordinateurs dans un inventaire |
| `BiosVersion` | String | `Win32_BIOS.SMBIOSBIOSVersion` |
| `OperatingSystem` | String | Édition de Windows, par exemple `Microsoft Windows 11 Pro` |
| `Version`, `Build` | String | Version du noyau et numéro de build, par exemple `10.0.26100` et `26100` |
| `Architecture` | String | `64-bit` ou `32-bit` |
| `InstallDate` | DateTime | Date d'installation de Windows (une mise à jour de fonctionnalités peut la changer) |
| `Processor` | String | Nom du premier processeur, espaces superflus retirés |
| `ProcessorCount` | Int32 | Nombre de sockets de processeur |
| `Cores`, `LogicalProcessors` | Int32 | Totaux pour tous les processeurs |
| `Memory` | String | Mémoire utilisable par Windows, par exemple `16 GB` |
| `MemoryBytes` | Int64 | Même valeur en octets |
| `MemoryUsedPercent` | Double | Mémoire utilisée au moment de la requête |
| `Disks` | Object[] | Un `HelpdeskToolkit.SystemReport.Disk` par disque fixe local, trié par lettre |
| `LastBootTime` | DateTime | Dernier démarrage complet de Windows |
| `Uptime` | TimeSpan | Temps écoulé depuis `LastBootTime`, pour trier et filtrer |
| `UptimeText` | String | Même valeur sous forme de texte, par exemple `12d 4h 7m` |
| `CollectedAt` | DateTime | Heure de la requête, lue sur l'ordinateur interrogé |

Chaque disque a `Drive`, `Label`, `FileSystem`, `Size`, `Free`, `FreePercent`, `SizeBytes` et `FreeBytes`. Dans l'affichage en liste, un disque s'affiche sur une ligne : `C: 100 GB free of 465.76 GB (21.5 %)`. Quand Windows ne donne pas la taille d'un volume, `FreePercent` est vide et la ligne indique `E: size not reported` : le volume ne semble donc pas plein.

### Affichage par défaut

La console affiche une courte sélection (`ComputerName`, `Manufacturer`, `Model`, `SerialNumber`, `OperatingSystem`, `Build`, `Processor`, `Memory`, `MemoryUsedPercent`, `Disks`, `UptimeText`), définie dans `HelpdeskToolkit.Types.ps1xml`. L'objet conserve toutes ses propriétés : utilisez `Get-SystemReport | Select-Object *` pour les voir toutes. `Disks` est une liste imbriquée : développez-la (`Select-Object -ExpandProperty Disks`) avant de l'envoyer à `Export-Csv`.

> [!NOTE]
> Les tailles utilisent des unités binaires (1 GB = 1024 MB), comme l'Explorateur de fichiers. Un disque vendu comme « 500 GB » (unités décimales) s'affiche donc `465.76 GB`. `Memory` est la mémoire utilisable par Windows, qui peut être légèrement inférieure à la mémoire installée quand une partie est réservée par le matériel ou la puce graphique.

## Exemples

```powershell
# Report of the local computer
Get-SystemReport

# Only the disks
Get-SystemReport | Select-Object -ExpandProperty Disks

# Has the computer restarted in the last 7 days?
Get-SystemReport | Where-Object { $_.Uptime.TotalDays -gt 7 }

# Short inventory of several computers in a CSV file
'PC-EXAMPLE01', 'PC-EXAMPLE02' | Get-SystemReport -ErrorAction Continue |
    Select-Object ComputerName, Model, SerialNumber, OperatingSystem, Build, UptimeText |
    Export-Csv -Path .\inventory.csv -NoTypeInformation
```

## Ordinateurs distants

| Exigence | Pourquoi |
|---|---|
| WinRM activé sur l'ordinateur distant (`Enable-PSRemoting`, souvent par GPO dans un domaine) | `Get-CimInstance -ComputerName` utilise WS-Management |
| Le pare-feu autorise WinRM (TCP 5985 pour HTTP) | Écouteur WinRM par défaut |
| L'utilisateur actuel peut interroger l'ordinateur distant | La commande ne stocke ni ne demande aucun identifiant |

Un ordinateur injoignable produit une erreur non bloquante qui le nomme (catégorie `ConnectionError`) ; les autres ordinateurs sont quand même rapportés. Ajoutez `-ErrorAction Stop` pour arrêter plutôt à la première erreur.

## Lire le temps depuis le dernier démarrage dans un billet

Un long temps depuis le dernier démarrage explique souvent des mises à jour en attente, des sessions lentes ou un pilote installé mais pas encore actif. Avant de demander à l'utilisateur de « redémarrer », notez qu'avec le **démarrage rapide** (Fast Startup, activé par défaut) le bouton **Arrêter** met en veille prolongée la session du noyau Windows au lieu de la fermer, donc `LastBootTime` peut ne pas changer. **Redémarrer** effectue toujours un démarrage complet.

## Tests

[`Tests/Public/Get-SystemReport.Tests.ps1`](../../Tests/Public/Get-SystemReport.Tests.ps1) simule `Get-CimInstance` avec un ordinateur fictif (`PC-EXAMPLE01`) : valeurs, ordre des disques, temps depuis le dernier démarrage, requêtes locales et distantes, entrée du pipeline et cas de l'ordinateur injoignable. Les tests ne lisent jamais l'ordinateur sur lequel ils s'exécutent.

---

**Référence :** [Get-CimInstance (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/cimcmdlets/get-ciminstance) · [Classe Win32_OperatingSystem (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-operatingsystem) · [Classe Win32_LogicalDisk (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-logicaldisk) · [Le démarrage rapide fait échouer la mise en veille prolongée ou l'arrêt (Microsoft Learn)](https://learn.microsoft.com/en-us/troubleshoot/windows-client/setup-upgrade-and-drivers/fast-startup-causes-system-hibernation-shutdown-fail)

---

[Sommaire](../../README.fr.md#commandes) · [Suivant : Test-NetworkHealth →](Test-NetworkHealth.fr.md)
