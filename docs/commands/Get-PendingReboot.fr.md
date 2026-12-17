# Get-PendingReboot

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](Get-PendingReboot.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](Get-PendingReboot.md)

Indique si Windows **attend un redémarrage**, **pourquoi**, et **depuis quand** l'ordinateur fonctionne. En lecture seule : elle ne redémarre jamais l'ordinateur.

Elle répond à une question posée avant tout long diagnostic : *cet ordinateur a-t-il simplement besoin d'un redémarrage ?* Elle permet aussi de vérifier la phrase « j'ai déjà redémarré ».

> [!NOTE]
> **Points clés**
>
> - En lecture seule, sans droits d'administrateur, sur l'ordinateur local.
> - Quatre signaux sont lus : la maintenance de Windows, Windows Update, un changement de nom de l'ordinateur et les opérations de fichiers prévues au prochain démarrage.
> - Les trois premiers donnent `Required`. Les opérations de fichiers seules donnent `Possible`, car n'importe quel programme d'installation peut laisser un fichier à supprimer.
> - Un signal illisible donne `Unknown`, jamais `NotRequired`.

## Syntaxe

```powershell
Get-PendingReboot [<CommonParameters>]
```

La commande n'a aucun paramètre propre. L'aide complète est aussi disponible dans PowerShell : `Get-Help Get-PendingReboot -Full`.

## Ce qui est vérifié

```mermaid
flowchart TB
    CMD["Get-PendingReboot"] --> STRONG{"Maintenance, Windows Update<br/>ou nom de l'ordinateur<br/>en attente ?"}
    STRONG -->|"oui"| REQ["Required"]
    STRONG -->|"non"| FILES{"Opérations de fichiers<br/>prévues ?"}
    FILES -->|"oui"| POS["Possible"]
    FILES -->|"non"| READ{"Tous les signaux<br/>ont pu être lus ?"}
    READ -->|"non"| UNK["Unknown"]
    READ -->|"oui"| NOT["NotRequired"]

    classDef cmd fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef test fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef warn fill:#070d1c,stroke:#ffb454,color:#ffffff
    classDef ok fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class CMD cmd
    class STRONG,FILES,READ test
    class REQ,POS,UNK warn
    class NOT ok
```

| Vérification | Où, sous `HKEY_LOCAL_MACHINE` | En attente quand | Résultat |
|---|---|---|---|
| `ComponentServicing` | `SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending` | La clé existe | `Required` |
| `WindowsUpdate` | `SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired` | La clé existe | `Required` |
| `ComputerRename` | `SYSTEM\CurrentControlSet\Control\ComputerName`, sous-clés `ActiveComputerName` et `ComputerName` | Les deux valeurs `ComputerName` diffèrent | `Required` |
| `FileOperations` | `SYSTEM\CurrentControlSet\Control\Session Manager`, valeur `PendingFileRenameOperations` | La valeur n'est pas vide | `Possible` |

L'heure du dernier démarrage et le temps de fonctionnement viennent de `Win32_OperatingSystem`.

> [!TIP]
> **« Je l'éteins tous les soirs », mais le temps de fonctionnement est de plusieurs jours ?** Comparez `LastBootTime` avec ce que dit l'utilisateur. Avec le démarrage rapide, *Arrêter* met l'ordinateur dans un état d'hibernation au lieu d'un arrêt complet, et Microsoft demande de choisir **Redémarrer** pour terminer les mises à jour en attente ([Microsoft Learn, article écrit pour Windows 10](https://learn.microsoft.com/en-us/troubleshoot/windows-client/setup-upgrade-and-drivers/updates-not-install-with-fast-startup)).

## Sortie

Nom de type : `HelpdeskToolkit.PendingReboot`. Un objet pour l'ordinateur.

| Propriété | Type | Signification |
|---|---|---|
| `ComputerName` | String | Nom de l'ordinateur local |
| `Status` | String | `NotRequired`, `Unknown`, `Possible` ou `Required` |
| `RebootRequired` | Boolean | `True` seulement quand `Status` vaut `Required` |
| `Reasons` | String[] | Une ligne par signal en attente ou illisible, prête à coller dans le billet |
| `FileOperationCount` | Int32 | Nombre de fichiers à supprimer ou à remplacer au prochain démarrage ; vide quand il n'a pas pu être lu |
| `LastBootTime` | DateTime | Dernier démarrage de Windows ; vide quand CIM ne répond pas |
| `Uptime`, `UptimeText` | TimeSpan, String | Temps écoulé depuis le dernier démarrage, pour trier et pour lire |
| `Checks` | Object[] | Quatre objets `HelpdeskToolkit.PendingReboot.Check` : `Name`, `Status` (`Pending`, `Clear` ou `Unknown`), `Detail` |
| `CollectedAt` | DateTime | Moment où les valeurs ont été lues |

### Affichage par défaut

Exemple avec des valeurs **fictives** (une mise à jour installée, le redémarrage reporté) :

```text
PS> Get-PendingReboot

ComputerName : PC-EXAMPLE01
Status       : Required
Reasons      : {Windows Update is waiting for a restart}
LastBootTime : 2026-01-03 08:00:00
UptimeText   : 12d 4h 7m
Checks       : {ComponentServicing: Clear, WindowsUpdate: Pending, ComputerRename: Clear, FileOperations: Clear}
```

La date suit le format régional de l'ordinateur.

## Exemples

```powershell
# Is a restart pending, and why?
Get-PendingReboot

# Only the reasons, to copy into the ticket
Get-PendingReboot | Select-Object -ExpandProperty Reasons

# The four signals as a table
Get-PendingReboot | Select-Object -ExpandProperty Checks

# At the start of an installation script
if ((Get-PendingReboot).RebootRequired) { 'Restart before installing' }

# The same result as a section of the HTML report for the ticket
Export-HelpdeskReport -Section Restart
```

La section d'[`Export-HelpdeskReport`](Export-HelpdeskReport.fr.md) affiche les raisons, les quatre signaux et le temps de fonctionnement, avec une carte orange pour `Required` et `Possible`.

## Que faire du résultat

| Statut | Étape suivante |
|---|---|
| `Required` | Demander à l'utilisateur d'enregistrer son travail, puis choisir **Redémarrer** (pas *Arrêter*). Relancer la commande après le redémarrage : le signal devrait avoir disparu. |
| `Possible` | Poursuivre le diagnostic. Si une installation a échoué ou vient de se terminer, un redémarrage termine les opérations de fichiers. |
| `Unknown` | Lire `Reasons` : la propriété nomme le signal qui n'a pas pu être lu. Ne pas conclure que rien n'est en attente. |
| `NotRequired` | Aucun des quatre signaux n'est en attente. Regarder le temps de fonctionnement, puis continuer avec [`Test-NetworkHealth`](Test-NetworkHealth.fr.md) ou [`Get-DiskHealth`](Get-DiskHealth.fr.md). |

## Choix de conception

| Choix | Pourquoi |
|---|---|
| Les opérations de fichiers sont `Possible`, pas `Required` | `PendingFileRenameOperations` énumère les fichiers à déplacer ou à supprimer au prochain démarrage. Un programme d'installation qui laisse un seul fichier temporaire suffit à la remplir : la traiter comme une preuve ferait demander des redémarrages qui ne règlent rien. |
| Illisible veut dire `Unknown` | Une clé absente veut dire « rien en attente », un accès refusé veut dire « non vérifié ». La fonction interne `Get-RegistryKeyState` distingue les deux : une clé absente est une réponse, un accès refusé est une erreur. |
| Vue 64 bits du registre | Dans un PowerShell 32 bits, `HKLM:\SOFTWARE` affiche silencieusement `WOW6432Node`, où ces clés ne sont pas. La fonction interne ouvre explicitement la vue 64 bits. |
| Les chemins de fichiers sont comptés, pas affichés | Ils contiennent souvent le nom de l'utilisateur. Le nombre suffit pour le billet. |
| Elle ne redémarre jamais | Une commande de diagnostic ne doit pas fermer le travail de l'utilisateur. La décision reste au technicien et à l'utilisateur. |
| Les outils de gestion ne sont pas vérifiés | Configuration Manager garde son propre état, accessible seulement là où son client est installé. L'aide le dit, au lieu de laisser croire que tout a été couvert. |

## Tests

[`Tests/Public/Get-PendingReboot.Tests.ps1`](../../Tests/Public/Get-PendingReboot.Tests.ps1) remplace la fonction de registre et `Get-CimInstance` par des données fictives : chaque signal seul, plusieurs ensemble, des noms qui ne diffèrent que par la casse, des suppressions et des remplacements comptés par paires, aucun chemin de fichier dans le résultat, un accès refusé, un nom absent et un temps de fonctionnement indisponible. [`Get-RegistryKeyState`](../../Tests/Private/Get-RegistryKeyState.Tests.ps1) est testée sur une clé temporaire du lecteur `TestRegistry:` de Pester.

---

**Référence :** [PendingReboot resource of ComputerManagementDsc (DSC Community), source des emplacements du registre](https://github.com/dsccommunity/ComputerManagementDsc/blob/main/source/DSCResources/DSC_PendingReboot/DSC_PendingReboot.psm1) · [Determine pending reboot status (Microsoft Dev Blogs, 2013, archivé)](https://devblogs.microsoft.com/scripting/determine-pending-reboot-statuspowershell-style-part-1/) · [MoveFileEx function (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-movefileexa) · [SetComputerNameEx function](https://learn.microsoft.com/en-us/windows/win32/api/sysinfoapi/nf-sysinfoapi-setcomputernameexw) · [Win32_OperatingSystem class](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-operatingsystem)

---

[← Précédent : Get-DiskHealth](Get-DiskHealth.fr.md) · [Sommaire](../../README.fr.md#commandes) · [Suivant : Get-CrashHistory →](Get-CrashHistory.fr.md)
