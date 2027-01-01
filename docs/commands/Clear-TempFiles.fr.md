# Clear-TempFiles

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](Clear-TempFiles.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](Clear-TempFiles.md)

Supprime les anciens fichiers des dossiers temporaires pour libérer de l'espace disque. C'est la **seule commande du module qui modifie l'ordinateur** : elle offre donc un aperçu avec `-WhatIf`, demande confirmation avant chaque dossier et refuse tout dossier qui n'est pas un dossier temporaire.

Elle répond à la question qui suit un disque plein : *combien d'espace peut-on libérer sans risque, tout de suite ?*

> [!NOTE]
> **Points clés**
>
> - Pas en lecture seule : elle supprime des fichiers. `-WhatIf` montre un aperçu et ne supprime rien ; par défaut, elle demande avant chaque emplacement (impact `High`).
> - Deux emplacements fixes seulement : `User` (par défaut) et `Windows`, qui exige des droits d'administrateur. Aucun chemin libre n'est accepté.
> - Seuls les fichiers créés et modifiés il y a plus de `-OlderThanDays` jours (par défaut `7`) sont supprimés ; les fichiers en cours d'utilisation sont ignorés et comptés.
> - Retourne un objet `HelpdeskToolkit.TempCleanup` par emplacement qui a passé les vérifications de sécurité.

## Syntaxe

```powershell
Clear-TempFiles [-Location <String[]>] [-OlderThanDays <Int32>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

| Paramètre | Type | Par défaut | Description |
|---|---|---|---|
| `-Location` | `String[]` | `User` | `User` (dossier temporaire de l'utilisateur actuel), `Windows` (`C:\Windows\Temp`, exige les droits d'administrateur), ou les deux. Aucun chemin libre n'est accepté. |
| `-OlderThanDays` | `Int32` | `7` | Seuls les fichiers créés **et** modifiés il y a plus de ce nombre de jours sont supprimés. De 0 à 3650. |
| `-WhatIf` | `Switch` | désactivé | Montre ce qui serait supprimé et l'espace que cela libérerait. Ne supprime rien. |
| `-Confirm` | `Switch` | activé (impact `High`) | Demande confirmation avant chaque emplacement. `-Confirm:$false` supprime sans demander, pour un script. |

L'aide complète est aussi disponible dans PowerShell : `Get-Help Clear-TempFiles -Full`.

## Comment elle décide

```mermaid
flowchart TD
    LOC["Emplacement fixe<br/>User ou Windows"] --> SAFE{"Contrôles de sécurité<br/>sur le chemin"}
    SAFE -->|"Refusé"| ERR["Erreur, rien n'est listé"]
    SAFE -->|"Accepté"| WALK["Parcours du dossier<br/>les liens ne sont jamais suivis"]
    WALK --> AGE{"Créé et modifié<br/>avant la limite ?"}
    AGE -->|"Non"| KEEP["Conservé"]
    AGE -->|"Oui"| ASK{"WhatIf ou<br/>confirmation"}
    ASK -->|"Aperçu ou Non"| REPORT["Objet résultat"]
    ASK -->|"Oui"| DEL["Suppression de chaque fichier<br/>en cours d'utilisation : ignoré"]
    DEL --> DIRS["Suppression des anciens sous-dossiers vides"]
    DIRS --> REPORT

    classDef src fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef test fill:#070d1c,stroke:#ffb454,color:#ffffff
    classDef act fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef out fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class LOC,WALK src
    class SAFE,AGE,ASK test
    class DEL,DIRS act
    class ERR,KEEP,REPORT out
```

### Contrôles de sécurité

Avant que quoi que ce soit ne soit listé, le chemin de chaque emplacement doit respecter toutes les règles. Un emplacement refusé est signalé comme une erreur, et l'emplacement suivant est quand même traité.

| Règle | Exemple refusé |
|---|---|
| Chemin absolu | `Temp` |
| Pas la racine d'un lecteur | `C:\` |
| Pas un dossier système ou de profil (`%windir%`, `%USERPROFILE%`, `%ProgramFiles%`, `%ProgramData%`, `%LOCALAPPDATA%`, `%APPDATA%`) | `C:\Windows` |
| À l'intérieur d'un dossier nommé `Temp` ou `Tmp` | `C:\Windows\System32` |
| Le dossier existe | `C:\Missing-Example\Temp` |

### Ce qui est conservé

| Élément | Pourquoi |
|---|---|
| Fichiers créés ou modifiés au cours des `-OlderThanDays` derniers jours | Un programme d'installation en cours ou une application ouverte peut encore en avoir besoin. Un fichier copié aujourd'hui garde son ancienne date de modification mais reçoit une nouvelle date de création : les deux dates sont donc vérifiées. |
| Fichiers en cours d'utilisation, en lecture seule ou à accès refusé | Leur suppression échoue ; ils sont comptés dans `FilesSkipped` et le nettoyage continue. |
| Jonctions et liens symboliques | Jamais suivis : un lien dans un dossier temporaire pourrait pointer vers des documents. |
| Fichiers qui ont changé depuis le parcours | La confirmation peut rester longtemps à l'écran. Chaque fichier est vérifié de nouveau juste avant sa suppression : modifié depuis, déjà disparu ou maintenant derrière un lien, il est ignoré et compté. |
| Sous-dossiers créés ou modifiés récemment, ou non vides | Un vieux dossier dont le contenu a changé hier sert encore à un programme, même s'il est vide maintenant. `Delete()` est appelé sans récursivité : un dossier qui a du contenu n'est donc jamais supprimé. |
| Le dossier temporaire lui-même | Windows et les applications s'attendent à ce qu'il existe. |

## Sortie

Nom de type : `HelpdeskToolkit.TempCleanup`. Un objet par emplacement ayant passé les contrôles de sécurité.

| Propriété | Type | Signification |
|---|---|---|
| `ComputerName` | String | Nom de l'ordinateur local |
| `Location`, `Path` | String | `User` ou `Windows`, et le dossier nettoyé |
| `OlderThanDays` | Int32 | Limite d'âge utilisée |
| `FilesFound`, `SizeFound`, `BytesFound` | Int32, String, Int64 | Fichiers assez anciens pour être supprimés, et leur taille totale |
| `Cleaned` | Boolean | `False` avec `-WhatIf`, quand la confirmation a été refusée, ou quand rien n'était assez ancien |
| `FilesRemoved`, `FilesSkipped`, `FoldersRemoved` | Int32 | Ce qui a réellement été fait |
| `Freed`, `BytesFreed` | String, Int64 | Espace libéré |
| `UnreadableFolders` | Int32 | Dossiers qui n'ont pas pu être listés (accès refusé) |

### Affichage par défaut

Exemple avec des valeurs **fictives**, d'abord en aperçu, puis pour de vrai :

```text
PS> Clear-TempFiles -WhatIf
What if: Performing the operation "Remove 1250 files (812.4 MB) older than 7 days" on target "C:\Users\example\AppData\Local\Temp".

Location     : User
FilesFound   : 1250
SizeFound    : 812.4 MB
Cleaned      : False
FilesRemoved : 0
FilesSkipped : 0
Freed        : 0 B

PS> Clear-TempFiles -Confirm:$false

Location     : User
FilesFound   : 1250
SizeFound    : 812.4 MB
Cleaned      : True
FilesRemoved : 1243
FilesSkipped : 7
Freed        : 806.1 MB
```

## Exemples

```powershell
# Preview: what would be removed, and how much space it would free
Clear-TempFiles -WhatIf

# Remove the old files of the current user, after a confirmation
Clear-TempFiles

# Elevated PowerShell: both folders, files older than 30 days, no question (maintenance script)
Clear-TempFiles -Location User, Windows -OlderThanDays 30 -Confirm:$false

# Before and after: free space of C: around the cleanup
(Get-DiskHealth).Volumes | Where-Object Drive -eq 'C:'
Clear-TempFiles -Confirm:$false | Select-Object Location, Freed, FilesSkipped
(Get-DiskHealth).Volumes | Where-Object Drive -eq 'C:'
```

## Choix de conception

| Choix | Pourquoi |
|---|---|
| `SupportsShouldProcess` avec `ConfirmImpact = 'High'` | La convention PowerShell pour une commande qui modifie le système : `-WhatIf` et `-Confirm` fonctionnent comme dans toute applet de commande intégrée. `High` correspond à la valeur par défaut de `$ConfirmPreference` : la commande demande donc confirmation, sauf indication contraire. |
| Une confirmation par emplacement, pas par fichier | Un dossier temporaire peut contenir des milliers de fichiers ; une question par fichier pousserait le technicien à répondre *Yes to All* sans lire. La question indique le nombre de fichiers, leur taille et le dossier. |
| Emplacements fixes, aucun paramètre `-Path` | Une faute de frappe dans un chemin ne peut pas diriger la commande vers un dossier de documents. Les emplacements viennent d'une fonction privée, `Get-TempLocation`, que les tests remplacent par un dossier du `TestDrive` de Pester. |
| Parcours de dossier maison plutôt que `Get-ChildItem -Recurse` | La fonction privée `Get-TempFileCandidate` vérifie l'attribut `ReparsePoint` de chaque élément et ne suit jamais un lien, aussi bien dans Windows PowerShell 5.1 que dans PowerShell 7. Un dossier qui ne peut pas être listé est compté au lieu d'arrêter le parcours. |
| Deuxième vérification juste avant chaque suppression | Un utilisateur standard peut généralement créer des dossiers dans `C:\Windows\Temp`, alors que le nettoyage s'exécute en administrateur. Un dossier remplacé par une jonction après le parcours enverrait la suppression ailleurs. La fonction privée `Test-PathWithoutLink` vérifie chaque dossier entre le fichier et le dossier temporaire. Elle rend l'intervalle très court ; elle ne peut pas le fermer complètement, car la vérification et la suppression restent deux opérations. |
| Nom au pluriel | `PSUseSingularNouns` est désactivée pour cette fonction seulement, avec la raison dans le code : la commande vide les dossiers temporaires dans leur ensemble, et le nom a été publié dans la feuille de route. |
| Ni Nettoyage de disque ni Assistant Stockage | Ces outils nettoient davantage (cache de Windows Update, Corbeille), mais s'exécutent d'un bloc, sans objet d'aperçu. Cette commande fait une seule chose et en rend compte. |

## Tests

[`Tests/Public/Clear-TempFiles.Tests.ps1`](../../Tests/Public/Clear-TempFiles.Tests.ps1) crée de vrais fichiers et dossiers, avec des âges choisis, dans un dossier `Temp` du `TestDrive` de Pester : l'aperçu `-WhatIf` ne supprime rien, les anciens fichiers et les anciens dossiers vides sont supprimés, les récents sont conservés, `-OlderThanDays` est respecté, un fichier verrouillé est ignoré, une jonction vers un autre dossier n'est pas suivie, un fichier modifié ou un dossier remplacé par une jonction après le parcours est conservé, et chaque règle de sécurité refuse son exemple de chemin (avec `-WhatIf` comme seconde protection). [`Get-TempFileCandidate`](../../Tests/Private/Get-TempFileCandidate.Tests.ps1) et [`Get-TempLocation`](../../Tests/Private/Get-TempLocation.Tests.ps1) ont leurs propres tests.

---

**Référence :** [Everything you wanted to know about ShouldProcess (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/scripting/learn/deep-dives/everything-about-shouldprocess) · [about_Preference_Variables: ConfirmPreference](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_preference_variables) · [FileSystemInfo.Attributes and ReparsePoint (.NET)](https://learn.microsoft.com/en-us/dotnet/api/system.io.fileattributes) · [DirectoryInfo.Delete (.NET)](https://learn.microsoft.com/en-us/dotnet/api/system.io.directoryinfo.delete) · [Free up drive space in Windows](https://support.microsoft.com/en-us/windows/free-up-drive-space-in-windows-85529ccb-c365-490d-b548-831022bc9b32)

---

[← Précédent : Get-CrashHistory](Get-CrashHistory.fr.md) · [Sommaire](../../README.fr.md#commandes) · [Suivant : Export-HelpdeskReport →](Export-HelpdeskReport.fr.md)
