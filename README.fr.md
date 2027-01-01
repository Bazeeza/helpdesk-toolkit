<h1 align="center">Helpdesk Toolkit</h1>

<p align="center">
  <a href="README.fr.md"><img src="https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge" alt="Français"/></a>
  <a href="README.md"><img src="https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge" alt="English"/></a>
</p>

<p align="center">
  <b>Un module PowerShell qui transforme les premières minutes d'un billet de soutien technique en vérifications répétables et en lecture seule.</b><br>
  Rapport système · État du réseau · Logiciels installés · Santé des disques · Redémarrage en attente · Historique des plantages · Rapport HTML pour le billet
</p>

<p align="center">
  <img src="https://img.shields.io/badge/PowerShell-5.1%20%7C%207-2b9dff?style=flat-square&logo=powershell&logoColor=white" alt="Windows PowerShell 5.1 et PowerShell 7"/>
  <img src="https://img.shields.io/badge/Tests-Pester%205-3fe0a0?style=flat-square" alt="Testé avec Pester 5"/>
  <img src="https://img.shields.io/badge/Licence-MIT-555?style=flat-square" alt="Licence MIT"/>
  <img src="https://img.shields.io/badge/Auteur-bazeeza-c792ea?style=flat-square" alt="Auteur : bazeeza"/>
  <br>
  <a href="https://github.com/Bazeeza/helpdesk-toolkit/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Bazeeza/helpdesk-toolkit/ci.yml?branch=main&style=flat-square&label=CI" alt="État de la CI"/></a>
  <a href="https://github.com/Bazeeza/helpdesk-toolkit/actions/workflows/markdown.yml"><img src="https://img.shields.io/github/actions/workflow/status/Bazeeza/helpdesk-toolkit/markdown.yml?branch=main&style=flat-square&label=Markdown" alt="État de la CI Markdown"/></a>
  <a href="CHANGELOG.fr.md"><img src="https://img.shields.io/badge/Version-1.2.0-ffb454?style=flat-square" alt="Version 1.2.0"/></a>
</p>

| Élément | Contenu |
|---|---|
| Objectif | Transformer les premières minutes d'un billet de soutien technique en vérifications répétables, en lecture seule, dont les résultats peuvent être filtrés, exportés ou joints au billet |
| Technologies | Windows PowerShell 5.1 et PowerShell 7, CIM, registre Windows, journaux d'événements Windows, Pester 5, PSScriptAnalyzer, markdownlint, lychee, GitHub Actions |
| Niveau | Intermédiaire |
| Contenu | Un module PowerShell de huit commandes avec leur aide dans le terminal, une page de référence par commande, des scripts d'exemple pour les billets courants, des tests Pester et des captures faites à partir de données fictives |
| Statut | Stable : version 1.2.0 publiée le 2027-01-01 (1.1.0 le 2026-12-16, 1.0.0 le 2026-11-09), chaque changement dans le [journal des modifications](CHANGELOG.fr.md) |
| Lire en premier | [Démarrage rapide](#démarrage-rapide), puis le [tableau des commandes](#commandes) |

> [!NOTE]
> **Points clés**
>
> - Huit commandes (les six de la version 1.0.0, plus `Get-PendingReboot` et `Get-CrashHistory`, publiées dans la 1.1.0) fonctionnent sous Windows PowerShell 5.1 et PowerShell 7 et renvoient des objets que l'on peut filtrer, exporter en CSV ou placer dans un rapport HTML.
> - Chaque commande ne fait que lire l'ordinateur, sauf `Clear-TempFiles` (aperçu avec `-WhatIf`, confirmation par défaut) et `Export-HelpdeskReport`, qui ne crée que son fichier de rapport.
> - `Get-InstalledSoftware` lit le registre et n'interroge jamais `Win32_Product`.
> - Chaque commande a une aide complète dans le terminal : `Get-Help <commande> -Full` et `Get-Help about_HelpdeskToolkit`.
> - PSScriptAnalyzer et Pester tournent dans la CI et en local avec `.\Invoke-Tests.ps1`.

> **En bref (français) :** module PowerShell de diagnostic pour le soutien technique, compatible avec Windows PowerShell 5.1 (le shell présent sur tous les postes Windows). **Version 1.0.0**, six commandes : `Get-SystemReport` (Windows, matériel, numéro de série, mémoire, disques, temps depuis le dernier démarrage), `Test-NetworkHealth` (diagnostic réseau couche par couche, avec la couche en panne et sa cause probable), `Get-InstalledSoftware` (logiciels lus dans le registre, jamais par `Win32_Product`), `Get-DiskHealth` (espace libre et santé des disques), `Clear-TempFiles` (la seule commande qui modifie le poste : aperçu avec `-WhatIf`, confirmation par défaut) et `Export-HelpdeskReport` (un rapport HTML autonome à joindre au billet, thème sombre ou clair). Ajoutées dans la version 1.1.0, avec leur section dans le rapport HTML : `Get-PendingReboot` (Windows attend-il un redémarrage, et pourquoi) et `Get-CrashHistory` (redémarrages inattendus, codes d'arrêt et plantages d'applications des derniers jours, lus dans les journaux d'événements). Chaque commande a une aide complète dans le terminal (`Get-Help <commande> -Full`, `Get-Help about_HelpdeskToolkit`), le dossier `examples` montre des scripts pour les billets courants, et les captures d'écran sont faites à partir de données fictives. Le code est vérifié à chaque modification : PSScriptAnalyzer et tests Pester sous PowerShell 5.1 et 7.

---

## Pourquoi ce module

Les premières questions de presque chaque billet sont les mêmes : *quelle version de Windows, combien d'espace libre, le réseau fonctionne-t-il jusqu'à la passerelle, le logiciel est-il installé, depuis quand l'ordinateur tourne-t-il ?* Les taper à la main est lent, et les réponses finissent en captures d'écran dans le billet.

`HelpdeskToolkit` y répond avec des commandes qui :

- **ne font que lire** l'ordinateur (la seule commande qui supprime des fichiers, `Clear-TempFiles`, montre un aperçu avec `-WhatIf` et demande avant d'agir ; `Export-HelpdeskReport` ne crée que son fichier de rapport) ;
- renvoient des **objets**, pour que les mêmes données puissent être filtrées, exportées en CSV ou placées dans un rapport HTML ;
- fonctionnent sous **Windows PowerShell 5.1**, déjà installé sur chaque poste Windows 10 et Windows 11 ;
- sont **testées** avec Pester et des simulations (mocks), pour que les tests ne dépendent jamais de l'ordinateur sur lequel ils tournent.

## Architecture

```mermaid
flowchart LR
    T["Technicien"] -->|"Import-Module"| PSD["HelpdeskToolkit.psd1<br/>manifeste"]
    PSD --> PSM["HelpdeskToolkit.psm1<br/>chargeur"]
    PSM -->|"dot-sourcing d'abord"| PRIV["Private<br/>fonctions d'aide"]
    PSM -->|"dot-sourcing et export"| PUB["Public<br/>commandes"]
    PUB -.->|"utilisent"| PRIV
    PUB -->|"lisent"| SRC["CIM, registre,<br/>journaux d'événements,<br/>pile réseau"]
    PUB -->|"objets"| OUT["Console, CSV,<br/>rapport HTML"]

    classDef entry fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef module fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef code fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    classDef data fill:#070d1c,stroke:#ffb454,color:#ffffff
    class T entry
    class PSD,PSM module
    class PRIV,PUB code
    class SRC,OUT data
```

Détails et raisons de chaque choix : [docs/architecture.fr.md](docs/architecture.fr.md).

## Démarrage rapide

```powershell
# Get the code
git clone https://github.com/Bazeeza/helpdesk-toolkit.git
cd helpdesk-toolkit

# If the files came from a downloaded ZIP, remove the "downloaded from the Internet" mark
Get-ChildItem -Recurse -File | Unblock-File

# Load the module for the current session and list its commands
Import-Module .\HelpdeskToolkit\HelpdeskToolkit.psd1
Get-Command -Module HelpdeskToolkit
```

### Premier contrôle d'un billet : Get-SystemReport

```powershell
# Windows edition and build, model, serial number, memory, disks and uptime
Get-SystemReport

# Has the computer really restarted this week?
Get-SystemReport | Where-Object { $_.Uptime.TotalDays -gt 7 }

# Free space of each fixed disk, as a table
Get-SystemReport | Select-Object -ExpandProperty Disks
```

La console affiche une vue courte ; toutes les propriétés restent sur l'objet (`Select-Object *`). Toutes les propriétés, les sources de données et les prérequis à distance : [docs/commands/Get-SystemReport.fr.md](docs/commands/Get-SystemReport.fr.md).

### « J'ai déjà redémarré » : Get-PendingReboot

```powershell
# Is Windows waiting for a restart, why, and since when is it running?
Get-PendingReboot

# Only the reasons, one line each, for the ticket
Get-PendingReboot | Select-Object -ExpandProperty Reasons
```

`Required` veut dire que la maintenance de Windows, Windows Update ou un changement de nom de l'ordinateur est en attente. `Possible` veut dire que seules des opérations de fichiers sont prévues au prochain démarrage, ce que beaucoup de programmes d'installation laissent derrière eux. La commande ne redémarre jamais l'ordinateur. Signaux, statuts et étapes suivantes : [docs/commands/Get-PendingReboot.fr.md](docs/commands/Get-PendingReboot.fr.md).

### « Il redémarre tout seul » : Get-CrashHistory

```powershell
# Unexpected restarts, stop codes, application crashes and hangs of the last 14 days
Get-CrashHistory

# Only the reasons for the last 30 days, one line each, for the ticket
Get-CrashHistory -Days 30 | Select-Object -ExpandProperty Reasons

# The programs that crash or hang the most
Get-CrashHistory | Select-Object -ExpandProperty TopApplications
```

`Unstable` veut dire que Windows a redémarré sans arrêt propre : un code d'arrêt non nul était un écran bleu, un code nul fait penser à une perte de courant, à un arrêt forcé ou à un gel. `ApplicationIssues` veut dire que seuls des programmes ont planté ou cessé de répondre. `Unknown` veut dire qu'un journal n'a pas pu être lu ou ne remonte pas assez loin pour affirmer que rien ne s'est passé. La commande lit les journaux Système et Application sans droits d'administrateur, ne garde que le nom et la version des programmes, et n'efface jamais un journal. Événements, statuts et étapes suivantes : [docs/commands/Get-CrashHistory.fr.md](docs/commands/Get-CrashHistory.fr.md).

### « Je n'ai pas Internet » : Test-NetworkHealth

```powershell
# Link, IPv4 address or APIPA, gateway, public IP, DNS and HTTPS port, in that order
Test-NetworkHealth

# The six steps as a table: Pass, Warning, Fail or Skipped
Test-NetworkHealth | Select-Object -ExpandProperty Checks

# Can this computer reach the network printer on its printing port?
Test-NetworkHealth -TargetHost 'print01.corp.example.com' -Port 9100
```

Le résultat nomme la première couche en échec (`FailedStep`) et ce qu'elle signifie (`Diagnosis`), par exemple *problème DHCP* pour une adresse en `169.254.x.x`. Une passerelle qui ignore le ping est signalée en `Warning` quand le trafic passe quand même, tout comme un serveur DNS muet alors qu'un autre répond. Étapes, statuts et choix de conception : [docs/commands/Test-NetworkHealth.fr.md](docs/commands/Test-NetworkHealth.fr.md).

### « Est-ce installé, quelle version ? » : Get-InstalledSoftware

```powershell
# Is a browser installed, which version and since when?
Get-InstalledSoftware -Name '*Chrome*', '*Firefox*'

# What changed last? The ten most recently installed or updated programs
Get-InstalledSoftware | Sort-Object -Property InstallDate -Descending | Select-Object -First 10

# Software inventory as a CSV file for the ticket
Get-InstalledSoftware | Export-Csv -Path .\software.csv -NoTypeInformation -Encoding UTF8
```

La liste est celle de *Programmes et fonctionnalités* : programmes 64 bits, 32 bits (`WOW6432Node`) et par utilisateur, lus dans le registre. La commande n'interroge jamais `Win32_Product`, qui fait vérifier, et parfois réparer, chaque paquet MSI par Windows Installer. Sources, entrées masquées et sortie : [docs/commands/Get-InstalledSoftware.fr.md](docs/commands/Get-InstalledSoftware.fr.md).

### « Mon disque est plein » : Get-DiskHealth et Clear-TempFiles

```powershell
# Free space of each volume and health reported by each drive, with one overall status
Get-DiskHealth

# Only the problems, one line each, for the ticket
Get-DiskHealth | Select-Object -ExpandProperty Issues

# Preview: how much would removing temporary files older than 7 days free? Removes nothing
Clear-TempFiles -WhatIf

# Do it, after a confirmation
Clear-TempFiles
```

`Get-DiskHealth` signale un volume sous 15 % (`Warning`) ou 5 % (`Critical`) d'espace libre et lit l'état de santé que rapporte chaque disque physique ; la température, l'usure et les compteurs d'erreurs s'ajoutent dans une session élevée. Règles et sortie : [docs/commands/Get-DiskHealth.fr.md](docs/commands/Get-DiskHealth.fr.md).

`Clear-TempFiles` est la seule commande qui modifie l'ordinateur. Elle ne nettoie que des dossiers temporaires fixes, garde les fichiers récents et ceux en cours d'utilisation, ne suit jamais les liens, et demande avant chaque dossier, sauf si `-Confirm:$false` est donné. Contrôles de sécurité et sortie : [docs/commands/Clear-TempFiles.fr.md](docs/commands/Clear-TempFiles.fr.md).

### Remettre le billet : Export-HelpdeskReport

```powershell
# System, network, disk health, pending restart, crash history and installed software in one HTML file, in the current folder
Export-HelpdeskReport

# On the desktop with the ticket number, then open it in the browser
Export-HelpdeskReport -Path "$env:USERPROFILE\Desktop" -TicketNumber 'INC-0042' -PassThru | Invoke-Item

# Only the sections that matter for this ticket
Export-HelpdeskReport -Section Network, Disk
```

Un seul fichier autonome à joindre au billet : des cartes de synthèse colorées selon le statut, puis le détail de chaque section. La feuille de style est intégrée et la page n'exécute aucun script : elle s'ouvre donc hors ligne et depuis un courriel. Elle suit le thème sombre ou clair du système, a un sélecteur de thème et s'imprime sur fond blanc. Un diagnostic qui échoue est écrit *Non collecté* avec la raison, et chaque valeur lue sur l'ordinateur est encodée en HTML. Mise en page et choix de conception : [docs/commands/Export-HelpdeskReport.fr.md](docs/commands/Export-HelpdeskReport.fr.md).

> [!NOTE]
> Le rapport contient le numéro de série et les adresses réseau de l'ordinateur : ne le partagez que par le billet.

## À quoi ressemble le rapport

Produit par [`examples/New-SampleReport.ps1`](examples/New-SampleReport.ps1) à partir de **résultats fictifs** (ordinateur `PC-EXAMPLE01`, adresses de documentation `192.0.2.x`), jamais à partir d'un vrai ordinateur. La passerelle ignore le ping alors que le trafic passe, et le lecteur C: est sous le seuil de 15 % : la page montre donc chaque couleur de statut. Windows Update attend un redémarrage, et un programme d'exemple a planté trois fois et cessé de répondre une fois au cours des 14 derniers jours.

| Thème sombre | Thème clair |
|---|---|
| ![Synthèse du rapport en thème sombre : en-tête, six cartes de synthèse et section Système](docs/images/report-dark.png) | ![Synthèse du rapport en thème clair : en-tête, six cartes de synthèse et section Système](docs/images/report-light.png) |

<details>
<summary>Sections Santé des disques et Logiciels installés</summary>

![Section Santé des disques avec un avertissement, les disques physiques et le tableau des logiciels installés, thème sombre](docs/images/report-disk-dark.png)

</details>

<details>
<summary>Sections Redémarrage en attente et Historique des plantages</summary>

![Section Redémarrage en attente avec Windows Update en attente, et section Historique des plantages avec les vérifications, le programme le plus fréquent et les événements récents, thème sombre](docs/images/report-crashes-dark.png)

</details>

> [!NOTE]
> Les captures montrent le rapport tel que le module le produit, avec ses libellés en anglais.

## Commandes

| Commande | Ce à quoi elle répond | Modifie l'ordinateur ? |
|---|---|---|
| [`Get-SystemReport`](docs/commands/Get-SystemReport.fr.md) | Quel Windows, quel matériel, combien de mémoire, depuis quand tourne-t-il, quel est le numéro de série ? | Non |
| [`Test-NetworkHealth`](docs/commands/Test-NetworkHealth.fr.md) | Où le réseau s'arrête-t-il : carte, adresse IP ou APIPA, passerelle, Internet, DNS ou port distant ? | Non |
| [`Get-InstalledSoftware`](docs/commands/Get-InstalledSoftware.fr.md) | L'application est-elle installée, quelle version, depuis quand ? Lu dans le registre, jamais par `Win32_Product`, prêt pour le CSV | Non |
| [`Get-DiskHealth`](docs/commands/Get-DiskHealth.fr.md) | Combien d'espace libre reste-t-il, et le disque signale-t-il un problème de santé ? | Non |
| [`Get-PendingReboot`](docs/commands/Get-PendingReboot.fr.md) | Windows attend-il un redémarrage, pourquoi, et depuis quand l'ordinateur fonctionne-t-il ? | Non |
| [`Get-CrashHistory`](docs/commands/Get-CrashHistory.fr.md) | Windows a-t-il redémarré de façon inattendue, avec quel code d'arrêt, et quels programmes plantent ou ne répondent plus ? | Non |
| [`Clear-TempFiles`](docs/commands/Clear-TempFiles.fr.md) | Libérer de l'espace en sécurité, avec `-WhatIf` pour l'aperçu et `-Confirm` pour approuver | Oui, après une confirmation |
| [`Export-HelpdeskReport`](docs/commands/Export-HelpdeskReport.fr.md) | Un seul fichier HTML autonome à joindre au billet, en thème sombre ou clair | Crée un fichier |

## Aide dans le terminal

Chaque commande a une page d'aide complète, lisible sans navigateur :

```powershell
Get-Help Test-NetworkHealth -Full        # description, parameters, examples, notes
Get-Help Test-NetworkHealth -Examples    # only the examples
Get-Help Test-NetworkHealth -Online      # opens the reference page of this repository
Get-Help about_HelpdeskToolkit           # overview: commands, safety, a typical ticket
```

> [!NOTE]
> L'aide dans le terminal est en anglais, et `-Online` ouvre la page de référence anglaise. Les versions françaises sont liées depuis le [tableau des commandes](#commandes).

## Exemples

Le dossier [examples](examples/README.fr.md) combine les commandes pour les billets courants : un court résumé pour les notes du billet, un tri de l'espace disque qui ne nettoie que sur demande, un inventaire des logiciels en CSV, et le rapport d'exemple ci-dessus.

```powershell
.\examples\Get-TicketSummary.ps1 -TicketNumber 'INC-0042' -CopyToClipboard
.\examples\Invoke-DiskSpaceTriage.ps1
```

`Test-NetworkHealth` automatise les six étapes de la méthode couche par couche du [runbook de dépannage réseau](https://github.com/Bazeeza/Technical-Runbooks/blob/main/04-Network-Troubleshooting/README.fr.md) de [Technical Runbooks](https://github.com/Bazeeza/Technical-Runbooks/blob/main/README.fr.md).

## Contrôles de qualité

| Contrôle | Où | Ce qu'il détecte |
|---|---|---|
| PSScriptAnalyzer | Exécuteur Linux | Verbes non approuvés, variables inutilisées, syntaxe que Windows PowerShell 5.1 ne comprend pas |
| Pester 5 | Windows PowerShell 5.1 et PowerShell 7 | Résultats faux, aide manquante, exports qui ne correspondent pas au manifeste, fichiers que la 5.1 lirait mal |
| markdownlint et lychee | Exécuteur Linux | Markdown cassé et liens brisés entre les documents |
| [Données personnelles](.github/workflows/personal-data.yml) | Exécuteur Linux | Adresses courriel autres que le contact public et les domaines d'exemple, adresses de VPN maillé, motifs privés facultatifs d'un secret du dépôt, dans n'importe quel fichier suivi |

La même analyse et les mêmes tests se lancent sur un poste avec une seule commande :

```powershell
.\Invoke-Tests.ps1
```

## Structure du dépôt

```text
helpdesk-toolkit/
├── HelpdeskToolkit/        le module : manifeste, chargeur, fonctions Public et Private
│   └── en-US/              rubrique d'aide about_HelpdeskToolkit
├── examples/               scripts pour les billets courants et le rapport d'exemple
├── Tests/                  tests Pester et réglages de l'analyseur pour les tests
├── docs/                   architecture, décisions de conception, une page par commande, captures
├── Invoke-Tests.ps1        PSScriptAnalyzer et Pester, en local et dans la CI
├── CHANGELOG.md            ce qui a changé dans chaque version
└── CONTRIBUTING.md         comment ajouter une commande et les règles à respecter
```

Chaque document `.md` a sa version française `.fr.md` dans le même dossier.

## Contribuer et licence

Lisez [CONTRIBUTING.fr.md](CONTRIBUTING.fr.md) avant d'ajouter une commande. Publié sous la [licence MIT](LICENSE).
