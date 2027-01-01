# Get-CrashHistory

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](Get-CrashHistory.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](Get-CrashHistory.md)

Résume les **redémarrages inattendus** et les **plantages d'applications** des derniers jours, à partir des journaux d'événements Système et Application. En lecture seule : elle n'efface et ne modifie jamais un journal.

Elle répond à « mon ordinateur redémarre tout seul » et à « ce programme se ferme sans arrêt » avec des **dates et des nombres** plutôt qu'avec des impressions.

> [!NOTE]
> **Points clés**
>
> - En lecture seule, sans droits d'administrateur, sur l'ordinateur local.
> - Quatre sortes d'événements sont lues : les redémarrages inattendus (41), les arrêts inattendus (6008), les plantages d'applications (1000) et les applications qui ne répondent plus (1002).
> - Un redémarrage avec un code d'arrêt non nul était un écran bleu ; un code nul fait penser à une perte de courant, à un arrêt forcé ou à un gel.
> - Un journal illisible, ou qui commence après le premier jour de la période, donne `Unknown`, jamais `Stable`.
> - Seuls le nom et la version d'un programme sont gardés : les chemins sont laissés de côté.

## Syntaxe

```powershell
Get-CrashHistory [[-Days] <Int32>] [<CommonParameters>]
```

| Paramètre | Type | Défaut | Signification |
|---|---|---|---|
| `-Days` | Int32 | `14` | Nombre de jours à remonter, de 1 à 90. La période commence à minuit. |

L'aide complète est aussi disponible dans PowerShell : `Get-Help Get-CrashHistory -Full`.

## Ce qui est vérifié

```mermaid
flowchart TB
    CMD["Get-CrashHistory"] --> SYS{"Événement 41 ou 6008<br/>dans le journal Système ?"}
    SYS -->|"oui"| UNST["Unstable"]
    SYS -->|"non"| APP{"Événement 1000 ou 1002<br/>dans le journal Application ?"}
    APP -->|"oui"| APPI["ApplicationIssues"]
    APP -->|"non"| READ{"Les deux journaux sont lisibles<br/>et couvrent toute la période ?"}
    READ -->|"non"| UNK["Unknown"]
    READ -->|"oui"| STB["Stable"]

    classDef cmd fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef test fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef warn fill:#070d1c,stroke:#ffb454,color:#ffffff
    classDef ok fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class CMD cmd
    class SYS,APP,READ test
    class UNST,APPI,UNK warn
    class STB ok
```

| Vérification | Journal | Fournisseur | ID d'événement | Signification |
|---|---|---|---|---|
| `UnexpectedRestart` | Système | `Microsoft-Windows-Kernel-Power` | 41 | Windows a redémarré sans arrêt propre. `BugcheckCode` est le code d'arrêt, ou 0. |
| `UnexpectedShutdown` | Système | `EventLog` | 6008 | L'arrêt précédent était inattendu. |
| `ApplicationCrash` | Application | `Application Error` | 1000 | Un programme a cessé de fonctionner. |
| `ApplicationHang` | Application | `Application Hang` | 1002 | Un programme ne répondait plus et a été fermé. |

> [!TIP]
> **Code d'arrêt 0 sur chaque événement 41 ?** Microsoft explique qu'un code de vérification de bogue nul peut indiquer un problème d'alimentation, alors qu'un code non nul est l'erreur d'arrêt écrite avant le redémarrage ([Microsoft Learn, dépannage avancé de l'événement 41](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/event-id-41-restart)). Demandez si l'ordinateur a été débranché, ou si le bouton d'alimentation a été maintenu enfoncé.
>
> La même page dit qu'un événement 41 écrit après un appui prolongé sur le bouton d'alimentation a une valeur `PowerButtonTimestamp` non nulle. La commande la lit : le détail de l'événement devient `Restarted after the power button was held down`, et `Reasons` compte ces redémarrages. Demandez ensuite **pourquoi** l'utilisateur a forcé le redémarrage : le vrai problème est souvent un gel.

## Sortie

Nom de type : `HelpdeskToolkit.CrashHistory`. Un objet pour l'ordinateur.

| Propriété | Type | Signification |
|---|---|---|
| `ComputerName` | String | Nom de l'ordinateur local |
| `Days`, `Since` | Int32, DateTime | La période lue : nombre de jours, et son premier jour à minuit |
| `Status` | String | `Stable`, `Unknown`, `ApplicationIssues` ou `Unstable` |
| `Reasons` | String[] | Une ligne par constat ou par source illisible, prête à coller dans le billet |
| `PeriodCovered` | Boolean | `True` quand les deux journaux ont pu être lus et remontent au premier jour ; sinon, `Reasons` dit pourquoi |
| `UnexpectedRestartCount` | Int32 | Nombre d'événements 41 ; vide quand le journal n'a pas pu être lu |
| `UnexpectedShutdownCount` | Int32 | Nombre d'événements 6008 ; vide quand le journal n'a pas pu être lu |
| `ApplicationCrashCount` | Int32 | Nombre d'événements 1000 ; vide quand le journal n'a pas pu être lu |
| `ApplicationHangCount` | Int32 | Nombre d'événements 1002 ; vide quand le journal n'a pas pu être lu |
| `StopCodes` | String[] | Codes d'arrêt distincts des événements 41, en hexadécimal (`0x0000009F`) |
| `TopApplications` | Object[] | Jusqu'à cinq objets `HelpdeskToolkit.CrashHistory.Application` : `Application`, `Crashes`, `Hangs`, `Total`, `LastSeen` |
| `Events` | Object[] | Chaque événement trouvé, du plus récent au plus ancien : `TimeCreated`, `Category`, `EventId`, `Application`, `Version`, `StopCode`, `Detail` |
| `Checks` | Object[] | Quatre objets `HelpdeskToolkit.CrashHistory.Check` : `Name`, `Status` (`Found`, `Clear` ou `Unknown`), `Count`, `Detail` |
| `CollectedAt` | DateTime | Moment où les journaux ont été lus |

### Affichage par défaut

Exemple avec des valeurs **fictives** (un écran bleu, un programme qui se ferme sans arrêt) :

```text
PS> Get-CrashHistory

ComputerName    : PC-EXAMPLE01
Days            : 14
Status          : Unstable
Reasons         : {1 unexpected restart(s) (Kernel-Power 41), last on 2026-01-14 09:12; stop code(s): 0x0000009F, 1 unexpected shutdown(s) (EventLog 6008), last on 2026-01-14 09:12, 3 application crash(es) (Application Error 1000), last on 2026-01-14 16:30; most frequent: editor.exe (2)}
TopApplications : {editor.exe (2), viewer.exe (1)}
Checks          : {UnexpectedRestart: Found, UnexpectedShutdown: Found, ApplicationCrash: Found, ApplicationHang: Clear}
```

Les dates de `Reasons` utilisent toujours le format `yyyy-MM-dd HH:mm` : la ligne se lit de la même façon dans tous les billets.

## Exemples

```powershell
# What crashed in the last 14 days?
Get-CrashHistory

# Only the reasons for the last 30 days, to copy into the ticket
Get-CrashHistory -Days 30 | Select-Object -ExpandProperty Reasons

# Every event, newest first
Get-CrashHistory | Select-Object -ExpandProperty Events | Format-Table

# The programs that crash or hang the most
Get-CrashHistory | Select-Object -ExpandProperty TopApplications

# The same result as a section of the HTML report for the ticket
Export-HelpdeskReport -Section Crashes
```

La section d'[`Export-HelpdeskReport`](Export-HelpdeskReport.fr.md) couvre les 14 derniers jours : constats, les quatre vérifications, les programmes les plus fréquents et les 20 événements les plus récents, avec une carte rouge pour `Unstable` et une carte orange pour `ApplicationIssues`.

## Que faire du résultat

| Statut | Étape suivante |
|---|---|
| `Unstable` avec un code d'arrêt | Noter le code dans le billet et le chercher dans la [liste des codes de vérification de bogue](https://learn.microsoft.com/en-us/windows-hardware/drivers/debugger/bug-check-code-reference2). Vérifier les pilotes et les mises à jour installés juste avant le premier événement, puis escalader avec les dates. |
| `Unstable` avec le code 0 | Demander si l'ordinateur a été débranché, si la batterie s'est vidée ou si le bouton d'alimentation a été maintenu enfoncé. Sinon, vérifier l'alimentation et la température, puis escalader. |
| `ApplicationIssues` | Regarder `TopApplications` : un seul programme qui plante encore et encore désigne ce programme (mise à jour, réparation, réinstallation) ; plusieurs programmes désignent l'ordinateur. Comparer les dates avec une mise à jour ou une installation. |
| `Unknown` | Lire `Reasons` : la propriété nomme la source qui n'a pas pu être lue, ou la date du plus ancien événement d'un journal trop court. Ne pas conclure que rien n'a planté. Pour un journal court, écrire « rien depuis cette date » dans le billet, ou réduire `-Days`. |
| `Stable` | Aucun redémarrage inattendu ni plantage enregistré dans la période. Lancer [`Get-PendingReboot`](Get-PendingReboot.fr.md) et [`Get-DiskHealth`](Get-DiskHealth.fr.md), ou élargir la période avec `-Days`. |

## Choix de conception

| Choix | Pourquoi |
|---|---|
| Les événements 41 et 6008 sont comptés à part | Un même incident écrit souvent les deux, à quelques secondes d'écart au démarrage suivant. Les additionner doublerait les incidents. |
| Le journal est ouvert avant d'être lu | `Get-WinEvent` peut répondre « aucun événement » pour un journal que l'utilisateur n'a pas le droit de lire. La fonction interne `Get-EventLogRecord` ouvre d'abord le journal avec `-ListLog` : un accès refusé devient `Unknown`, un journal vide reste un résultat vide. |
| « Aucun événement » n'est pas une erreur | `Get-WinEvent` signale un résultat vide par une erreur. La fonction interne le transforme en tableau vide : seules les vraies pannes mènent au statut `Unknown`. |
| Le plus ancien événement de chaque journal est vérifié | Un journal a une taille maximale, et il peut être effacé. Si le journal Système commence hier, « aucun redémarrage inattendu en 14 jours » n'est pas prouvé. La fonction interne `Get-EventLogStart` lit ce seul événement : la vérification coûte peu. |
| Seuls les noms et les versions sont gardés | Les événements contiennent aussi le chemin complet du programme et du module, souvent sous le profil de l'utilisateur. Le nom du programme suffit pour le billet. |
| La période commence à minuit | `-Days 1` veut alors dire « aujourd'hui et hier » : la même réponse à 9 h et à 17 h. |
| Elle n'efface jamais un journal | Une commande de diagnostic doit laisser les preuves en place pour le technicien suivant. |

## Tests

[`Tests/Public/Get-CrashHistory.Tests.ps1`](../../Tests/Public/Get-CrashHistory.Tests.ps1) remplace la fonction de lecture des journaux par des événements fictifs : rien de trouvé, un journal plus court que la période, un journal effacé, une perte de courant, un bouton d'alimentation maintenu enfoncé, un écran bleu avec son code d'arrêt, les événements 41 et 6008 d'un même incident, des plantages et des blocages de plusieurs programmes, le classement des programmes, aucun chemin dans le résultat, un accès refusé, une période hors limites et un événement avec moins de propriétés que prévu. [`Get-EventLogRecord`](../../Tests/Private/Get-EventLogRecord.Tests.ps1) est testée avec un `Get-WinEvent` simulé, y compris son erreur « aucun événement » et un accès refusé.

---

**Référence :** [Advanced troubleshooting for Event ID 41 (Microsoft Learn)](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/event-id-41-restart) · [Get-WinEvent (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent) · [Creating Get-WinEvent queries with FilterHashtable](https://learn.microsoft.com/en-us/powershell/scripting/samples/creating-get-winevent-queries-with-filterhashtable) · [Bug check code reference](https://learn.microsoft.com/en-us/windows-hardware/drivers/debugger/bug-check-code-reference2)

---

[← Précédent : Get-PendingReboot](Get-PendingReboot.fr.md) · [Sommaire](../../README.fr.md#commandes) · [Suivant : Clear-TempFiles →](Clear-TempFiles.fr.md)
