# Architecture du module

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](architecture.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](architecture.md)

Cette page explique comment `HelpdeskToolkit` est organisé, comment PowerShell le charge et pourquoi chaque choix de conception a été fait.

> [!NOTE]
> **Points clés**
>
> - Une fonction par fichier : `Public` contient les commandes exportées, `Private` les fonctions internes jamais exportées.
> - Le module racine dot-source `Private`, puis `Public`, et n'exporte que les noms de `Public`, que le manifeste énumère dans `FunctionsToExport`.
> - Windows PowerShell 5.1 est le minimum, les fichiers source sont en ASCII et le CI exécute les tests en 5.1 et en 7.
> - Les commandes de diagnostic ne font que lire ; `Clear-TempFiles` et `Export-HelpdeskReport` prennent en charge `-WhatIf` et `-Confirm`.
> - Les commandes retournent des objets ; `Export-HelpdeskReport` les collecte et `ConvertTo-ReportHtml` produit la page HTML.

## Organisation des dossiers

```text
helpdesk-toolkit/
├── HelpdeskToolkit/              Le module lui-même (le dossier à copier sur un poste)
│   ├── HelpdeskToolkit.psd1      Manifeste : version, version minimale de PowerShell, commandes exportées
│   ├── HelpdeskToolkit.psm1      Module racine : charge Private, puis Public, exporte Public
│   ├── HelpdeskToolkit.Types.ps1xml  Vue par défaut des objets de rapport dans la console
│   ├── Public/                   Une commande exportée par fichier, nom du fichier = nom de la commande
│   └── Private/                  Fonctions internes, jamais exportées (ConvertFrom-StorageCode, ConvertTo-InstallDate,
│                                 Format-ByteSize, Format-Uptime, Get-EventLogRecord, Get-EventLogStart, Get-RegistryKeyState,
│                                 Get-StorageReliability, Get-TempFileCandidate, Get-TempLocation, Get-UninstallRegistryEntry,
│                                 Test-DnsServer, Test-IcmpEcho, Test-PathWithoutLink, Test-TcpPort)
│                                 et les constructeurs du rapport HTML (ConvertTo-HtmlText, ConvertTo-ReportHtml,
│                                 ConvertTo-ReportTable, ConvertTo-StatusBadge, Get-ReportStatusLevel, Get-ReportStyleSheet)
├── Tests/
│   ├── Module.Tests.ps1          Règles que chaque commande doit respecter (aide, verbe, encodage...)
│   ├── Private/                  Un fichier de test par fonction interne
│   ├── Public/                   Un fichier de test par commande publique
│   └── PSScriptAnalyzerSettings.psd1
├── docs/                         Cette documentation
│   └── commands/                 Une page de référence par commande publique
├── Invoke-Tests.ps1              Mêmes vérifications sur un poste et dans GitHub Actions
└── PSScriptAnalyzerSettings.psd1 Règles de l'analyseur pour le module
```

## Chargement du module

```mermaid
sequenceDiagram
    participant T as Technicien
    participant PS as PowerShell
    participant M as HelpdeskToolkit.psm1
    T->>PS: Import-Module HelpdeskToolkit
    PS->>PS: Lire le manifeste - vérifier la version 5.1 ou ultérieure
    PS->>M: Exécuter le module racine
    M->>M: Dot-sourcer chaque fichier de Private
    M->>M: Dot-sourcer chaque fichier de Public
    M->>PS: Export-ModuleMember - noms publics seulement
    PS-->>T: Commandes publiques disponibles, fonctions internes cachées
```

Un fichier qui ne se charge pas arrête l'importation avec son nom dans le message d'erreur, au lieu de laisser un module à moitié chargé.

## Choix de conception

| Choix | Pourquoi |
|---|---|
| **Une fonction par fichier** | Une modification d'une commande touche un seul fichier : une pull request (demande de fusion) est donc facile à relire et l'historique de chaque commande reste lisible. |
| **Dossiers Public et Private** | Les fonctions internes comme `Format-ByteSize` peuvent changer librement sans briser les scripts qui utilisent le module, car personne à l'extérieur du module ne peut les appeler. |
| **Liste `FunctionsToExport` explicite** | PowerShell trouve les commandes sans charger le module (découverte des commandes), et un caractère générique ne peut pas exporter une fonction interne par erreur. Un test échoue si la liste et le dossier `Public` ne concordent pas. |
| **Windows PowerShell 5.1 comme minimum** | Il est installé sur chaque poste Windows 10 et Windows 11. Un outil de soutien technique ne peut pas exiger d'installer PowerShell 7 d'abord. Le CI exécute les tests en 5.1 et en 7. |
| **Fichiers source en ASCII** | Windows PowerShell 5.1 lit un fichier sans marque d'ordre des octets (BOM) avec la page de code ANSI : une lettre accentuée ou un tiret copié d'une page web devient du charabia ou une erreur de syntaxe. Un test vérifie chaque fichier. |
| **En lecture seule par défaut** | Les commandes de diagnostic ne font que lire. La seule commande qui modifie quelque chose, `Clear-TempFiles`, prend en charge `-WhatIf` et `-Confirm` (voir [plus bas](#la-seule-commande-qui-modifie-le-poste)). `Export-HelpdeskReport` crée un nouveau fichier, elle les prend donc aussi en charge, et ne remplace jamais un fichier sans `-Force`. |
| **Des objets, pas du texte** | Les commandes retournent des objets. Le technicien peut trier, filtrer, exporter en CSV ou construire le rapport HTML à partir des mêmes données, sans analyser de texte. |
| **Formatage invariant dans les rapports** | Les tailles et les nombres utilisent un point comme séparateur décimal sur chaque poste : deux rapports issus d'un poste en français et d'un poste en anglais peuvent ainsi être comparés. |
| **Valeur brute et texte lisible côte à côte** | `MemoryBytes` et `Memory`, `Uptime` et `UptimeText` : le nombre sert à trier et à filtrer, le texte sert au billet. |
| **CIM, pas les cmdlets WMI** | `Get-CimInstance` fonctionne dans Windows PowerShell 5.1 et PowerShell 7 ; `Get-WmiObject` n'existe pas dans PowerShell 7. Les requêtes à distance utilisent WinRM au lieu de DCOM. |
| **Vue par défaut courte, objet complet** | Un fichier de types choisit les propriétés affichées dans la console. Chaque propriété reste sur l'objet pour `Select-Object *`, le CSV et le rapport HTML. |
| **Un poste injoignable n'arrête pas les autres** | Les échecs à distance sont des erreurs non bloquantes qui nomment le poste. `-ErrorAction Stop` rétablit l'arrêt à la première erreur. |
| **Tests réseau par de petites fonctions .NET** | `Test-IcmpEcho` (classe `Ping`) et `Test-TcpPort` (classe `TcpClient`) se comportent de la même façon en 5.1 et en 7 et s'arrêtent après un court délai. `Test-Connection` a changé dans PowerShell 7, et `Test-NetConnection` peut attendre environ 20 secondes sur un port filtré. Comme ce sont des fonctions internes, elles sont aussi faciles à simuler (mock) dans les tests. |
| **Un diagnostic, pas seulement un statut** | `Test-NetworkHealth` retourne la première couche en échec et ce qu'elle signifie (`DHCP problem`, `DNS problem`...), la phrase qu'un technicien écrit dans le billet. |
| **Registre lu par une vue explicite** | `Get-UninstallRegistryEntry` ouvre `HKLM` avec `RegistryKey.OpenBaseKey` et la vue 64 bits ou 32 bits. Le lecteur `HKLM:` suivrait le redirecteur du registre : dans un PowerShell 32 bits, `HKLM:\SOFTWARE` affiche silencieusement `WOW6432Node`, et les programmes 64 bits disparaissent de la liste. |
| **Seule la frontière du système est simulée** | Chaque commande atteint Windows par quelques appels (classes CIM, cmdlets réseau, une fonction de registre). Les tests remplacent ces appels par des données fictives et vérifient réellement tout le reste ; la fonction de registre elle-même est testée sur une clé temporaire du lecteur `TestRegistry:` de Pester. |
| **Analyse indépendante de la culture** | Les dates écrites en texte par les programmes d'installation (`20260115`, `1/15/2026`) sont analysées avec la culture invariante : un poste en français canadien donne ainsi la même date qu'un poste en anglais. Une valeur illisible reste vide au lieu de devenir une date erronée. |
| **Codes traduits d'après la documentation, jamais devinés** | Les classes de stockage retournent des nombres (`MediaType = 4`). `ConvertFrom-StorageCode` les traduit avec les tables publiées par Microsoft et affiche toute autre valeur comme `Unknown (<code>)`. |
| **Les données manquantes sont signalées, pas cachées** | Sans élévation, Windows ne retourne aucun compteur de fiabilité des disques et aucune erreur. `Get-DiskHealth` définit `ReliabilityAvailable = False` au lieu de signaler zéro erreur qui n'a jamais été lue, et son statut est au moins `Unknown` quand aucun disque physique ne peut être lu. |
| **Une clé absente n'est pas un accès refusé** | Windows signale certains états par la seule présence d'une clé. `Get-RegistryKeyState` retourne `Exists = False` pour une clé absente, mais lève une erreur pour une clé illisible : `Get-PendingReboot` indique alors `Unknown` au lieu d'annoncer que rien n'est en attente. |
| **Un journal vide n'est pas un journal illisible** | `Get-WinEvent` signale « aucun événement » par une erreur, et peut donner la même réponse pour un journal que l'utilisateur n'a pas le droit de lire. `Get-EventLogRecord` ouvre d'abord le journal avec `-ListLog`, puis ne transforme que l'erreur « aucun événement » en tableau vide : `Get-CrashHistory` indique alors `Unknown` au lieu d'annoncer un ordinateur stable. |
| **Un journal court ne prouve pas une période calme** | Un journal d'événements a une taille maximale et peut être effacé. `Get-EventLogStart` lit la date du plus ancien événement, et `Get-CrashHistory` indique `Unknown` quand un journal commence après le premier jour de la période, avec la date dans les raisons. |
| **Une réussite doit venir de ce que l'on teste** | Un nom résolu peut venir du cache alors qu'un serveur DNS est mort, et un ping demandé pour la carte Wi-Fi peut partir par le câble. `Test-NetworkHealth` interroge chaque serveur DNS directement et donne un `Warning`, pas un `Pass`, quand la route par défaut appartient à une autre carte. |
| **Collecter, puis afficher** | `Export-HelpdeskReport` ne fait qu'appeler les commandes publiques et écrire le fichier ; `ConvertTo-ReportHtml` ne fait que transformer des objets en HTML. La page peut donc être testée avec des résultats fictifs, et les commandes continuent de retourner des objets au lieu de texte formaté. |
| **Toute valeur venant du poste est non fiable** | Les noms de programmes, les étiquettes et les messages d'erreur sont encodés en HTML à un seul endroit, `ConvertTo-HtmlText`, et la page interdit les scripts avec une Content-Security-Policy (voir [plus bas](#le-rapport-html)). |
| **Les tests et les exemples utilisent des valeurs de documentation** | Postes fictifs (`PC-EXAMPLE01`), la plage d'adresses `192.0.2.0/24` (RFC 5737) et le bloc MAC `00-00-5E-00-53-xx` (RFC 7042) : aucun vrai numéro de série, aucune vraie adresse ni aucun vrai nom d'hôte ne se retrouve dans le dépôt. |
| **L'aide vit à côté du code** | Un technicien a souvent un terminal et pas de navigateur. Chaque commande porte son aide complète (`Get-Help -Full`), `about_HelpdeskToolkit` donne la vue d'ensemble, et le premier `.LINK` pointe vers la page dans `docs/commands` pour `Get-Help -Online`. Les tests échouent quand une section manque : l'aide ne peut donc pas prendre de retard sur le code. |
| **Les captures d'écran viennent d'un script** | Les captures d'écran du README sont produites par [`examples/New-SampleReport.ps1`](../examples/New-SampleReport.ps1), qui fournit des résultats fictifs au même constructeur de page. Elles peuvent être générées de nouveau après toute modification du rapport, et ne montrent jamais un vrai poste. |

## Commandes

Le module est construit une commande à la fois, chacune avec ses tests et sa documentation. Le [CHANGELOG](../CHANGELOG.fr.md) consigne chaque version ; la version 1.0.0 fige les noms, les paramètres et les propriétés de sortie des six premières commandes, et la version 1.1.0 ajoute deux commandes sans les modifier. La version 1.2.0 n'ajoute aucune commande : elle corrige des résultats qui en disaient plus que ce qui avait été testé, et ajoute la propriété `PeriodCovered` à `Get-CrashHistory`.

| Commande | Rôle | Depuis |
|---|---|---|
| [`Get-SystemReport`](commands/Get-SystemReport.fr.md) | Système d'exploitation, processeur, mémoire, disques, temps de fonctionnement et numéro de série dans un seul objet | Disponible (0.2.0) |
| [`Test-NetworkHealth`](commands/Test-NetworkHealth.fr.md) | Les étapes du runbook de dépannage réseau, automatisées : carte réseau, adresse IP ou APIPA, passerelle, IP publique, DNS, port TCP | Disponible (0.3.0) |
| [`Get-InstalledSoftware`](commands/Get-InstalledSoftware.fr.md) | Programmes installés lus dans les clés de désinstallation 64 bits, 32 bits et par utilisateur, objets plats prêts pour le CSV | Disponible (0.4.0) |
| [`Get-DiskHealth`](commands/Get-DiskHealth.fr.md) | Espace libre de chaque volume par rapport à des seuils, santé signalée par chaque disque physique, un statut global et les problèmes | Disponible (0.5.0) |
| [`Clear-TempFiles`](commands/Clear-TempFiles.fr.md) | Supprime les anciens fichiers temporaires avec `-WhatIf` et `-Confirm`, emplacements fixes seulement, liens jamais suivis | Disponible (0.5.0) |
| [`Export-HelpdeskReport`](commands/Export-HelpdeskReport.fr.md) | Un fichier HTML autonome qui regroupe les diagnostics, pour le billet : quatre sections dans la 0.6.0, six depuis la 1.1.0 (redémarrage en attente et historique des plantages ajoutés) | Disponible (0.6.0) |
| [`Get-PendingReboot`](commands/Get-PendingReboot.fr.md) | Quatre signaux de redémarrage en attente lus dans le registre, un statut global, les raisons et le temps de fonctionnement | Disponible (1.1.0) |
| [`Get-CrashHistory`](commands/Get-CrashHistory.fr.md) | Redémarrages inattendus avec leurs codes d'arrêt, plantages et blocages d'applications lus dans les journaux Système et Application, les programmes les plus touchés et les raisons | Disponible (1.1.0) |

`Test-NetworkHealth` suit la méthode couche par couche du [runbook de dépannage réseau](https://github.com/Bazeeza/Technical-Runbooks/blob/main/04-Network-Troubleshooting/README.fr.md) du dépôt Technical Runbooks.

### Pourquoi le registre et non `Win32_Product`

`Get-InstalledSoftware` lit les clés de désinstallation du registre. Interroger la classe WMI `Win32_Product` semble plus simple, mais oblige Windows Installer à énumérer chaque paquet MSI et à lancer une vérification de cohérence qui peut **reconfigurer des applications installées** (événement 1035 dans le journal Application) et ralentir le poste. Un outil de diagnostic ne doit jamais modifier le poste qu'il diagnostique. Un test Pester vérifie que la commande n'appelle jamais `Get-CimInstance` ; détails dans [la page de la commande](commands/Get-InstalledSoftware.fr.md#choix-de-conception).

### La seule commande qui modifie le poste

`Clear-TempFiles` supprime des fichiers : elle suit donc la convention PowerShell des commandes qui modifient le système et ajoute ses propres protections :

| Protection | Comment |
|---|---|
| Aperçu | `SupportsShouldProcess` : `-WhatIf` indique le nombre de fichiers et l'espace qui serait libéré, et ne supprime rien. |
| Confirmation par défaut | `ConfirmImpact = 'High'` est égal à la valeur par défaut de `$ConfirmPreference` : PowerShell demande donc avant chaque emplacement. `-Confirm:$false` est un choix explicite, pour les scripts. |
| Aucun chemin libre | Deux emplacements fixes (`User`, `Windows`) résolus par une fonction interne. Le chemin résolu doit aussi passer cinq vérifications : absolu, pas une racine de lecteur, pas un dossier système ou de profil, dans un dossier `Temp`, existant. |
| Aucun lien suivi | Le parcours des dossiers vérifie l'attribut `ReparsePoint` et n'entre jamais dans une jonction ou un lien symbolique. |
| Deuxième vérification avant chaque suppression | La liste peut être vieille quand le technicien confirme. `Clear-TempFiles` relit les dates juste avant chaque suppression, et `Test-PathWithoutLink` vérifie qu'aucun dossier du chemin n'est devenu une jonction. |
| Fichiers récents et occupés conservés | Seuls les fichiers créés et modifiés avant la limite d'âge sont supprimés ; un fichier en cours d'utilisation est ignoré et compté. |

Ses tests créent de vrais fichiers dans le `TestDrive` de Pester et vérifient chaque protection, y compris une jonction qui pointe vers un dossier situé hors du dossier temporaire. Détails dans [la page de la commande](commands/Clear-TempFiles.fr.md#choix-de-conception).

### Le rapport HTML

`Export-HelpdeskReport` est construit à partir de petites fonctions internes, chacune testée séparément :

```mermaid
flowchart TB
    EXP["Export-HelpdeskReport<br/>collecte et écriture"] --> PAGE["ConvertTo-ReportHtml<br/>page et sections"]
    PAGE --> TABLE["ConvertTo-ReportTable<br/>lignes, badges, barres"]
    PAGE --> CSS["Get-ReportStyleSheet<br/>thèmes et impression"]
    TABLE --> BADGE["ConvertTo-StatusBadge"]
    BADGE --> LEVEL["Get-ReportStatusLevel<br/>ok, warn, crit, muted"]
    PAGE --> TEXT["ConvertTo-HtmlText<br/>texte invariant, encodé"]
    TABLE --> TEXT
    BADGE --> TEXT

    classDef pub fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef build fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef safe fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class EXP pub
    class PAGE,TABLE,CSS,BADGE,LEVEL build
    class TEXT safe
```

| Enjeu | Traitement |
|---|---|
| Injection | Chaque valeur passe par `ConvertTo-HtmlText` (`WebUtility.HtmlEncode`), les noms de classes des tableaux sont validés, et la page déclare `default-src 'none'; style-src 'unsafe-inline'` : un navigateur n'exécute donc aucun script, même si l'un d'eux s'était glissé dans la page. |
| Caractères invalides | Les caractères de contrôle sont retirés avant l'encodage : une vraie entrée de désinstallation se terminait par un caractère NUL, invalide en HTML. |
| Un seul vocabulaire de statut | `Pass`, `OK` et `Healthy` veulent dire la même chose dans des commandes différentes. `Get-ReportStatusLevel` les associe à quatre niveaux de couleur ; un mot inconnu n'est jamais affiché comme sain. Les mots de `Get-PendingReboot` et de `Get-CrashHistory` rejoignent les mêmes niveaux : `NotRequired`, `Stable` et `Clear` sont verts, `Required`, `Possible`, `ApplicationIssues`, `Pending` et `Found` orange, `Unstable` rouge. |
| Longues listes d'événements | La section Historique des plantages affiche les 20 événements les plus récents et indique combien il y en a au total ; les nombres et les programmes les plus fréquents résument le reste. |
| La couleur n'est pas le seul signal | Chaque badge écrit son mot : le rapport se lit donc en noir et blanc et avec un lecteur d'écran. Un test calcule le rapport de contraste WCAG de chaque couleur de statut dans les deux thèmes. |
| Autonome | Le CSS est intégré et rien n'est chargé de l'extérieur : le fichier s'ouvre hors ligne, depuis un billet ou un courriel. |
| Données manquantes | Une section en échec est écrite *Not collected* avec la raison, jamais omise en silence. |

Détails dans [la page de la commande](commands/Export-HelpdeskReport.fr.md#choix-de-conception).

---

**Référence :** [Windows Installer reconfigured all applications (Microsoft Learn)](https://learn.microsoft.com/en-us/troubleshoot/windows-server/admin-development/windows-installer-reconfigured-all-applications) · [about_Modules (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_modules) · [How to write a PowerShell module manifest (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/scripting/developer/module/how-to-write-a-powershell-module-manifest)

---

[← Précédent : Export-HelpdeskReport](commands/Export-HelpdeskReport.fr.md) · [Sommaire](../README.fr.md#architecture) · [Suivant : Exemples →](../examples/README.fr.md)
