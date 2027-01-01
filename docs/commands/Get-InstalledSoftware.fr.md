# Get-InstalledSoftware

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](Get-InstalledSoftware.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](Get-InstalledSoftware.md)

Liste les programmes installés sur l'ordinateur local : nom, version, éditeur, date d'installation, portée et architecture. La liste est celle qu'affiche *Programmes et fonctionnalités* dans le Panneau de configuration, lue depuis les clés de désinstallation du registre. En lecture seule, sans droits d'administrateur, et **jamais** par la classe `Win32_Product`.

Elle répond aux questions logicielles d'un billet : *l'application est-elle installée ? quelle version ? depuis quand ? qu'est-ce qui a été installé juste avant le début du problème ?*

> [!NOTE]
> **Points clés**
>
> - En lecture seule, sans droits d'administrateur ; elle lit seulement l'ordinateur local.
> - Lit trois clés de désinstallation du registre (64 bits, 32 bits et utilisateur courant) et n'interroge jamais `Win32_Product`.
> - `-Name` accepte les caractères génériques, `-Scope` vaut `All`, `Machine` ou `User`, et `-IncludeHidden` ajoute les composants système et les mises à jour.
> - Retourne un objet plat `HelpdeskToolkit.InstalledSoftware` par programme, prêt pour le CSV.

## Syntaxe

```powershell
Get-InstalledSoftware [[-Name] <String[]>] [-Scope <String>] [-IncludeHidden] [<CommonParameters>]
```

| Paramètre | Type | Par défaut | Description |
|---|---|---|---|
| `-Name` | `String[]` | tous les programmes | Noms affichés à chercher, caractères génériques acceptés (`'*Chrome*'`). Un nom qui ne correspond à rien ne renvoie rien, sans erreur. Premier paramètre positionnel. |
| `-Scope` | `String` | `All` | `Machine` (installé pour tous les utilisateurs), `User` (utilisateur actuel seulement) ou `All`. |
| `-IncludeHidden` | `Switch` | désactivé | Renvoie aussi les composants système et les mises à jour, que *Programmes et fonctionnalités* masque. |

L'aide complète est aussi disponible dans PowerShell : `Get-Help Get-InstalledSoftware -Full`.

## D'où vient la liste

Chaque programme d'installation qui enregistre un désinstalleur écrit une sous-clé sous une clé `Uninstall`. La commande en lit trois :

| Clé de registre | Contient | `Scope` | `Architecture` |
|---|---|---|---|
| `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall` | Programmes 64 bits installés pour tous les utilisateurs | `Machine` | `64-bit` |
| `HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall` | Programmes 32 bits installés pour tous les utilisateurs | `Machine` | `32-bit` |
| `HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall` | Programmes installés pour l'utilisateur actuel seulement (souvent dans `%LOCALAPPDATA%`) | `User` | vide |

```mermaid
flowchart LR
    CMD["Get-InstalledSoftware"] --> H64["HKLM, vue 64 bits<br/>Uninstall"]
    CMD --> H32["HKLM, vue 32 bits<br/>WOW6432Node"]
    CMD --> HCU["HKCU<br/>Uninstall"]
    H64 --> F{"Nom affiché ?<br/>Non masqué ?<br/>Correspond à -Name ?"}
    H32 --> F
    HCU --> F
    F -->|"Oui"| OBJ["Un objet plat<br/>par programme"]
    F -->|"Non"| SKIP["Ignoré"]
    OBJ --> OUT["Console, CSV,<br/>rapport HTML"]

    classDef cmd fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef reg fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef test fill:#070d1c,stroke:#ffb454,color:#ffffff
    classDef out fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class CMD cmd
    class H64,H32,HCU reg
    class F,SKIP test
    class OBJ,OUT out
```

Sur Windows 32 bits, il n'y a pas de clé `WOW6432Node` : l'unique liste `HKLM` est déclarée `32-bit`.

> [!IMPORTANT]
> **Les applications du Microsoft Store ne sont pas dans cette liste.** Ce sont des paquets d'applications, pas des programmes avec une clé de désinstallation : *Applications installées* dans Paramètres peut donc montrer une application que cette commande ne retourne pas. Avant d'écrire « pas installé » dans le billet, cherchez aussi le paquet dans le profil de l'utilisateur : `Get-AppxPackage -Name '*Teams*' | Select-Object Name, Version`. Lancez-la dans la session de l'utilisateur : par défaut, [`Get-AppxPackage`](https://learn.microsoft.com/en-us/powershell/module/appx/get-appxpackage) liste les paquets du profil actuel.

### Ce qui est masqué par défaut

Comme *Programmes et fonctionnalités*, la commande ignore :

| Entrée | Comment elle est reconnue | Affichée avec `-IncludeHidden` |
|---|---|---|
| Clé résiduelle sans nom | Aucune valeur `DisplayName` | Jamais : Windows ne l'affiche pas non plus |
| Composant système | `SystemComponent = 1` (défini par la propriété MSI `ARPSYSTEMCOMPONENT`) | Oui, avec `SystemComponent = True` |
| Mise à jour d'un autre programme | Une valeur `ParentKeyName`, ou un `ReleaseType` comme `Hotfix`, `Security Update` ou `Update Rollup` | Oui, avec `IsUpdate = True` |

## Sortie

Nom du type : `HelpdeskToolkit.InstalledSoftware`. Un objet par programme, trié par nom puis par version. Chaque propriété contient une seule valeur, donc `Export-Csv` les conserve toutes.

| Propriété | Type | Signification |
|---|---|---|
| `ComputerName` | String | Nom de l'ordinateur local |
| `Name` | String | `DisplayName`, le nom affiché dans *Programmes et fonctionnalités* |
| `Version` | String | `DisplayVersion`, tel qu'écrit par le programme d'installation (pas toujours un numéro de version valide) |
| `Publisher` | String | `Publisher` |
| `InstallDate` | DateTime | `InstallDate` converti depuis `yyyyMMdd` (ou un autre format courant) ; vide si absent ou illisible |
| `Scope` | String | `Machine` ou `User` |
| `Architecture` | String | `64-bit`, `32-bit`, ou vide pour un programme par utilisateur |
| `EstimatedSize`, `EstimatedSizeBytes` | String, Int64 | `EstimatedSize` (en kilooctets dans le registre) en texte lisible et en octets ; vide quand le programme d'installation n'en a pas écrit |
| `InstallLocation` | String | Dossier d'installation, quand le programme d'installation l'a écrit |
| `WindowsInstaller` | Boolean | `True` pour un paquet MSI |
| `ProductCode` | String | GUID du code de produit d'un paquet MSI (le nom de sa clé) |
| `SystemComponent`, `IsUpdate` | Boolean | Raison pour laquelle une entrée est masquée par défaut |
| `UninstallString`, `QuietUninstallString` | String | Commandes qui désinstallent le programme, telles qu'enregistrées |
| `RegistryPath` | String | Clé du programme, utilisable avec `Get-ItemProperty` |

> [!NOTE]
> Pour un paquet MSI, `InstallDate` est la **dernière fois que le produit a été installé, corrigé ou réparé**, pas toujours sa première installation (documentation de Windows Installer). Lisez-la comme « dernière modification le ».

### Affichage par défaut

La console affiche `Name`, `Version`, `Publisher`, `InstallDate`, `Scope` et `Architecture`. Exemple avec des programmes **fictifs** :

```text
PS> Get-InstalledSoftware -Name 'Example*'

Name              Version Publisher InstallDate           Scope   Architecture
----              ------- --------- -----------           -----   ------------
Example Browser   130.0   Fabrikam                        Machine 64-bit
Example Chat      1.2     Fabrikam                        User
Example Editor    2.4.1   Contoso   1/15/2026 12:00:00 AM Machine 64-bit
Example VPN Agent 5.0     Contoso   3/1/2025 12:00:00 AM  Machine 32-bit
```

## Exemples

```powershell
# Is a browser installed, which version, since when?
Get-InstalledSoftware -Name '*Chrome*', '*Firefox*', '*Edge*'

# What was installed or updated last? A lead when "it worked yesterday"
Get-InstalledSoftware | Sort-Object -Property InstallDate -Descending | Select-Object -First 10

# Inventory of the computer as a CSV file for the ticket or for Excel
Get-InstalledSoftware |
    Select-Object ComputerName, Name, Version, Publisher, InstallDate, Scope, Architecture |
    Export-Csv -Path .\software.csv -NoTypeInformation -Encoding UTF8

# Same program in two versions? A common cause of conflicts
Get-InstalledSoftware | Group-Object -Property Name | Where-Object { $_.Count -gt 1 }

# Silent uninstall command of a program, before running it by hand
Get-InstalledSoftware -Name 'Example Browser' | Select-Object -ExpandProperty QuietUninstallString

# On a remote computer, after copying the module on it
Invoke-Command -ComputerName 'PC-EXAMPLE01' -ScriptBlock {
    Import-Module -Name 'C:\Tools\HelpdeskToolkit\HelpdeskToolkit.psd1'
    Get-InstalledSoftware -Name '*VPN*'
}
```

## Choix de conception

| Choix | Pourquoi |
|---|---|
| Registre au lieu de `Win32_Product` | Microsoft avertit que `Win32_Product` n'est pas optimisé pour les requêtes et qu'une requête lance une vérification de cohérence de chaque paquet MSI installé, en « vérifiant et réparant l'installation », ce qui est lent et peut écrire des erreurs dans les journaux d'événements. Une commande de diagnostic ne doit pas modifier l'ordinateur. |
| Vues 64 bits et 32 bits explicites du registre | Le redirecteur du registre montre aux processus 32 bits la clé `WOW6432Node` à la place de `HKLM\SOFTWARE`. Ouvrir les clés avec `RegistryKey.OpenBaseKey` et une vue donne la même liste complète depuis Windows PowerShell 64 bits, 32 bits ou PowerShell 7. |
| Même filtre que *Programmes et fonctionnalités* | Le technicien compare le résultat avec ce que l'utilisateur voit à l'écran. Les entrées masquées restent à un commutateur près (`-IncludeHidden`). |
| Objets plats, pas de paramètre `-Path` pour le CSV | `Export-Csv` fait déjà l'export ; un objet plat exporte chaque valeur. Le rapport HTML du module utilisera les mêmes objets. |
| Dates d'installation analysées avec la culture invariante | `1/15/2026` doit donner le 15 janvier aussi sur un poste en français canadien. Une date illisible reste vide plutôt que de devenir une date erronée. |
| Ordinateur local seulement | Lire le registre d'un autre ordinateur exige le service Registre à distance, souvent désactivé. La communication à distance PowerShell (`Invoke-Command`) est la voie prise en charge. |
| Utilisateur actuel seulement pour `HKCU` | Les programmes par utilisateur des autres utilisateurs se trouvent dans leur propre `NTUSER.DAT`, chargé seulement pendant qu'ils sont connectés. Les lire exige des droits d'administrateur et sort du cadre de la commande. |

## Tests

[`Tests/Public/Get-InstalledSoftware.Tests.ps1`](../../Tests/Public/Get-InstalledSoftware.Tests.ps1) simule la fonction d'aide du registre avec des listes fictives 64 bits, 32 bits et par utilisateur : tri, entrées masquées, portée et architecture, conversion de la date d'installation et de la taille, codes de produit MSI, filtres avec caractères génériques, sortie CSV plate, affichage par défaut, et une vérification que `Get-CimInstance` n'est jamais appelé. La fonction d'aide `Get-UninstallRegistryEntry` est testée sur une clé temporaire dans le lecteur `TestRegistry:` de Pester, et `ConvertTo-InstallDate` avec plusieurs formats de date et une culture française canadienne.

---

**Référence :** [Working with software installations (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/scripting/samples/working-with-software-installations) · [Valeurs de la clé de registre Uninstall](https://learn.microsoft.com/en-us/windows/win32/msi/uninstall-registry-key) · [ARPSYSTEMCOMPONENT](https://learn.microsoft.com/en-us/windows/win32/msi/arpsystemcomponent) · [ARPSIZE](https://learn.microsoft.com/en-us/windows/win32/msi/arpsize) · [Redirecteur du registre](https://learn.microsoft.com/en-us/windows/win32/winprog64/registry-redirector) · [RegistryKey.OpenBaseKey (.NET)](https://learn.microsoft.com/en-us/dotnet/api/microsoft.win32.registrykey.openbasekey)

---

[← Précédent : Test-NetworkHealth](Test-NetworkHealth.fr.md) · [Sommaire](../../README.fr.md#commandes) · [Suivant : Get-DiskHealth →](Get-DiskHealth.fr.md)
