# Get-DiskHealth

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](Get-DiskHealth.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](Get-DiskHealth.md)

Vérifie l'espace libre de chaque volume fixe local et l'état de santé signalé par chaque disque physique, puis donne **un état global** et **une ligne par problème**. En lecture seule.

Elle répond aux deux questions de disque d'un billet : *l'ordinateur manque-t-il d'espace ?* et *le disque lui-même est-il en train de lâcher ?*

> [!NOTE]
> **Points clés**
>
> - En lecture seule. Les droits d'administrateur ne sont pas requis, mais seule une session élevée obtient habituellement les compteurs de température, d'usure et d'erreurs (`ReliabilityAvailable`).
> - Un volume est `Warning` sous `-WarningPercent` (par défaut `15`) et `Critical` sous `-CriticalPercent` (par défaut `5`) d'espace libre.
> - Retourne un objet `HelpdeskToolkit.DiskHealth` pour l'ordinateur, avec un `Status` global et une ligne par problème dans `Issues`.
> - L'état global est au moins `Unknown` quand aucun disque physique ne peut être lu.

## Syntaxe

```powershell
Get-DiskHealth [-WarningPercent <Int32>] [-CriticalPercent <Int32>] [<CommonParameters>]
```

| Paramètre | Type | Par défaut | Description |
|---|---|---|---|
| `-WarningPercent` | `Int32` | `15` | Un volume dont l'espace libre est inférieur à ce pourcentage de sa taille est `Warning`. De 1 à 99. |
| `-CriticalPercent` | `Int32` | `5` | Un volume dont l'espace libre est inférieur à ce pourcentage est `Critical`. De 1 à 99, inférieur à `-WarningPercent`. |

L'aide complète est aussi disponible dans PowerShell : `Get-Help Get-DiskHealth -Full`.

## Ce qui est vérifié

```mermaid
flowchart LR
    CMD["Get-DiskHealth"] --> VOL["Win32_LogicalDisk<br/>volumes fixes locaux"]
    CMD --> PD["MSFT_PhysicalDisk<br/>disques"]
    PD --> REL["MSFT_StorageReliabilityCounter<br/>quand Windows le fournit"]
    VOL --> V{"Espace libre<br/>sous un seuil ?"}
    PD --> H{"HealthStatus<br/>du disque"}
    REL --> C{"Erreurs, usure,<br/>température"}
    V --> OUT["Pire état<br/>et Issues"]
    H --> OUT
    C --> OUT

    classDef cmd fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef src fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef test fill:#070d1c,stroke:#ffb454,color:#ffffff
    classDef out fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class CMD cmd
    class VOL,PD,REL src
    class V,H,C test
    class OUT out
```

| Source | Ce qu'elle fournit | Règle d'état |
|---|---|---|
| `Win32_LogicalDisk` (`DriveType = 3`) | Taille et espace libre de chaque volume fixe local | `Critical` sous `-CriticalPercent`, `Warning` sous `-WarningPercent`, sinon `OK` ; `Unknown` quand la taille n'est pas signalée |
| `MSFT_PhysicalDisk` (espace de noms `root/Microsoft/Windows/Storage`, la classe derrière `Get-PhysicalDisk`) | Type de support (HDD, SSD), type de bus (SATA, NVMe, USB), taille, `HealthStatus`, `OperationalStatus` | `Healthy` donne `OK`, `Warning` donne `Warning`, `Unhealthy` donne `Critical`, toute autre valeur `Unknown` |
| `MSFT_StorageReliabilityCounter` (les données de `Get-StorageReliabilityCounter`) | Température, température maximale, usure, heures de fonctionnement, erreurs de lecture et d'écriture non corrigées | Fait passer un disque à `Warning` pour des erreurs non corrigées, une usure de 100 % ou plus, ou une température égale ou supérieure à son maximum |

L'état global `Status` est le pire trouvé, dans l'ordre `OK`, `Unknown`, `Warning`, `Critical`. Quand aucun disque physique ne peut être lu, le résultat est au moins `Unknown` : l'espace libre seul ne prouve pas que les disques sont en bonne santé.

> [!NOTE]
> Windows ne fournit en général les compteurs de fiabilité **qu'à une session élevée (administrateur)**. Sans droits d'administrateur, la requête ne renvoie rien et aucune erreur : la commande indique alors `ReliabilityAvailable = False` et laisse les compteurs vides. Lancez PowerShell en tant qu'administrateur pour les obtenir.

## Sortie

Nom de type : `HelpdeskToolkit.DiskHealth`. Un objet pour l'ordinateur.

| Propriété | Type | Signification |
|---|---|---|
| `ComputerName` | String | Nom de l'ordinateur local |
| `Status` | String | `OK`, `Unknown`, `Warning` ou `Critical` |
| `Healthy` | Boolean | `True` seulement quand `Status` vaut `OK` |
| `Issues` | String[] | Une ligne par problème, prête à coller dans le billet ; vide quand tout va bien |
| `Volumes` | Object[] | Un `HelpdeskToolkit.DiskHealth.Volume` par volume fixe local, trié par lettre |
| `PhysicalDisks` | Object[] | Un `HelpdeskToolkit.DiskHealth.PhysicalDisk` par disque, trié par numéro de disque |
| `WarningPercent`, `CriticalPercent` | Int32 | Seuils utilisés |
| `CollectedAt` | DateTime | Moment où les valeurs ont été lues |

**Volume :** `Drive`, `Label`, `FileSystem`, `Size`, `Free`, `FreePercent`, `SizeBytes`, `FreeBytes`, `Status`.

**Disque physique :** `DeviceId` (numéro de disque), `Name`, `MediaType`, `BusType`, `Size`, `SizeBytes`, `HealthStatus`, `OperationalStatus`, `ReliabilityAvailable`, `Temperature`, `TemperatureMax` (degrés Celsius), `Wear` (pourcentage, 100 = limite d'usure estimée), `PowerOnHours`, `ReadErrorsUncorrected`, `WriteErrorsUncorrected`, `Status`.

Les codes sont traduits avec les valeurs documentées pour `MSFT_PhysicalDisk` ; un code non documenté est affiché sous la forme `Unknown (<code>)` plutôt que deviné.

### Affichage par défaut

Exemple avec des valeurs **fictives** (un volume sous le seuil d'avertissement) :

```text
PS> Get-DiskHealth

ComputerName  : PC-EXAMPLE01
Status        : Warning
Issues        : {C: 41.2 GB free (8.6 %), warning below 15 %}
Volumes       : {C: 41.2 GB free (8.6 %) Warning}
PhysicalDisks : {Disk 0 SSD 476.94 GB Healthy}
```

## Exemples

```powershell
# Overall status and the problems found
Get-DiskHealth

# Only the problems, to copy into the ticket
Get-DiskHealth | Select-Object -ExpandProperty Issues

# Free space of each volume, as a table
Get-DiskHealth | Select-Object -ExpandProperty Volumes

# Every value of every drive (run as administrator for temperature, wear and errors)
Get-DiskHealth | Select-Object -ExpandProperty PhysicalDisks | Format-List *

# Stricter thresholds for a small SSD
Get-DiskHealth -WarningPercent 20 -CriticalPercent 10

# Low on space? Preview what Clear-TempFiles would free, without deleting anything
if (-not (Get-DiskHealth).Healthy) { Clear-TempFiles -WhatIf }
```

## Choix de conception

| Choix | Pourquoi |
|---|---|
| `Get-CimInstance` sur `MSFT_PhysicalDisk` plutôt que `Get-PhysicalDisk` | Mêmes données, et un seul point de simulation (mock) pour toutes les commandes du module (`Get-CimInstance`), si bien que les tests ne lisent jamais les vrais disques. Les codes numériques sont traduits dans une fonction privée, `ConvertFrom-StorageCode`. |
| C'est le disque qui juge de sa santé | `HealthStatus` est calculé par Windows et le micrologiciel du disque. La commande n'invente pas ses propres seuils sur les attributs SMART bruts, qui diffèrent d'un fabricant à l'autre. |
| Seuls les compteurs documentés déclenchent un avertissement | Erreurs non corrigées, usure à sa limite documentée de 100 %, et température au maximum que le disque déclare pour lui-même. Les autres valeurs sont affichées, pas jugées. |
| Des compteurs absents ne sont pas une erreur | Sans élévation, Windows ne renvoie aucun compteur. La commande le dit (`ReliabilityAvailable = False`) au lieu d'échouer ou de signaler zéro erreur alors que rien n'a été lu. |
| Seuils en pourcentage | Ils conviennent à toutes les tailles de volume et correspondent à ce qu'un technicien lit dans l'Explorateur de fichiers. Les valeurs par défaut (15 % et 5 %) sont un point de départ courant et peuvent être changées à chaque appel. |
| Ordinateur local seulement | Les classes de stockage sont interrogées localement ; la communication à distance PowerShell (`Invoke-Command`) exécute la commande sur un autre ordinateur. |

## Tests

[`Tests/Public/Get-DiskHealth.Tests.ps1`](../../Tests/Public/Get-DiskHealth.Tests.ps1) simule `Get-CimInstance` et la fonction de fiabilité avec des volumes, des disques et des compteurs fictifs : seuils à leurs limites, chaque code `HealthStatus`, tri des disques 2 et 10, conservation du pire état, chaque règle de compteur, classes de stockage absentes, liste de disques vide et requête de volumes qui échoue. [`ConvertFrom-StorageCode`](../../Tests/Private/ConvertFrom-StorageCode.Tests.ps1) et [`Get-StorageReliability`](../../Tests/Private/Get-StorageReliability.Tests.ps1) ont leurs propres tests.

---

**Référence :** [MSFT_PhysicalDisk class (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-hardware/drivers/storage/msft-physicaldisk) · [MSFT_StorageReliabilityCounter class](https://learn.microsoft.com/en-us/windows-hardware/drivers/storage/msft-storagereliabilitycounter) · [Win32_LogicalDisk class](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-logicaldisk) · [Get-PhysicalDisk](https://learn.microsoft.com/en-us/powershell/module/storage/get-physicaldisk)

---

[← Précédent : Get-InstalledSoftware](Get-InstalledSoftware.fr.md) · [Sommaire](../../README.fr.md#commandes) · [Suivant : Get-PendingReboot →](Get-PendingReboot.fr.md)
