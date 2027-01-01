# Journal des modifications

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](CHANGELOG.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](CHANGELOG.md)

Toutes les modifications notables de ce module sont consignées ici.
Le format suit [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) et les numéros de version suivent le [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.2.0] - 2027-01-01

Des résultats qui disent seulement ce qui a vraiment été testé. Aucune nouvelle commande, rien de retiré ni de renommé ; deux statuts peuvent changer pour le même ordinateur : `Get-CrashHistory` peut répondre `Unknown` là où elle disait `Stable`, et des étapes de `Test-NetworkHealth` peuvent être un `Warning` là où elles étaient un `Pass`.

### Ajouté

- `Get-CrashHistory` : propriété `PeriodCovered`. Quand un journal est vide ou commence après le premier jour de la période, une ligne de `Reasons` le dit, et le statut est `Unknown` au lieu de `Stable`.
- `Get-CrashHistory` : un redémarrage après un bouton d'alimentation maintenu enfoncé est distingué d'une perte de courant.
- `Test-NetworkHealth` : chaque serveur DNS de la carte est interrogé directement une fois le nom résolu. Un serveur muet fait de l'étape 5 un `Warning` qui le nomme, et ajoute plusieurs secondes au test.
- Fonctions internes `Get-EventLogStart` (date du plus ancien événement d'un journal), `Test-DnsServer` (ce serveur répond-il ?) et `Test-PathWithoutLink` (y a-t-il une jonction entre un fichier et son dossier racine ?).
- Documentation : liens *Précédent · Sommaire · Suivant* à la fin des huit pages de référence des commandes, de la page d'architecture et de la page des exemples, dans les deux langues, pour lire la référence dans l'ordre du tableau du README.
- CI : workflow de données personnelles (`personal-data.yml`) qui échoue sur une adresse courriel autre que le contact public et les domaines d'exemple, sur une adresse de VPN maillé, ou sur un motif privé du secret facultatif `PRIVATE_PATTERNS`, dans n'importe quel fichier suivi.

### Modifié

- `Test-NetworkHealth` : sans échec, `Diagnosis` nomme les étapes en avertissement au lieu de dire que toutes les couches ont répondu. Le rapport HTML et `examples/Get-TicketSummary.ps1` utilisent la même formulation.
- Le rapport d'exemple et ses captures d'écran montrent la nouvelle formulation.

### Corrigé

- `Clear-TempFiles` : chaque fichier est vérifié de nouveau juste avant sa suppression. Un fichier modifié depuis le parcours, ou un dossier remplacé par une jonction pendant que la confirmation était à l'écran, est ignoré.
- `Clear-TempFiles` : un vieux sous-dossier vide dont le contenu a changé récemment est conservé.
- `Test-NetworkHealth` : une route par défaut sans prochain saut, comme avec certaines connexions VPN, n'est plus une panne de passerelle.
- `Test-NetworkHealth` : un nom qui n'existe pas est signalé comme un problème de nom, pas comme une panne du serveur DNS.
- `Test-NetworkHealth -InterfaceAlias` : les étapes Internet et port ne sont plus un `Pass` quand Windows envoie le trafic par une autre carte.
- `Get-SystemReport` : un texte de remplissage comme `To be filled by O.E.M.` n'est plus retourné comme numéro de série.
- `Get-SystemReport` et `Get-DiskHealth` : les pourcentages gardent un point sur un poste en français, et un volume sans taille indique `size not reported` au lieu de `0 B`.
- `examples/Invoke-DiskSpaceTriage.ps1` refuse le nettoyage quand les compteurs d'un disque montrent des erreurs ; `examples/Export-SoftwareInventory.ps1` avertit au lieu d'écrire un fichier vide quand aucun programme ne correspond.
- Documentation : la liste des logiciels ne contient pas les applications du Microsoft Store affichées dans *Applications installées*.

## [1.1.0] - 2026-12-16

Redémarrage en attente et historique des plantages : deux nouvelles commandes en lecture seule, dans le terminal et dans le rapport HTML. Rien de ce qui existait dans la 1.0.0 n'a été retiré ni renommé.

### Ajouté

- `Get-PendingReboot` : indique si Windows attend un redémarrage, pourquoi, et depuis quand le poste fonctionne. Lit quatre signaux (maintenance de Windows, Windows Update, changement de nom du poste, opérations de fichiers prévues au prochain démarrage) et retourne `Required`, `Possible`, `Unknown` ou `NotRequired` avec une ligne par raison. En lecture seule, ne redémarre jamais le poste.
- Fonction interne `Get-RegistryKeyState` : présence d'une clé de registre et une de ses valeurs, dans la vue 64 bits ; une clé absente est une réponse, une clé illisible est une erreur.
- `examples/Get-TicketSummary.ps1` écrit une ligne `Restart` avec le statut et les raisons.
- Page de référence [docs/commands/Get-PendingReboot.md](docs/commands/Get-PendingReboot.fr.md).
- `Get-CrashHistory` : résume les redémarrages inattendus et les plantages d'applications des derniers jours (`-Days`, 14 par défaut, jusqu'à 90). Lit les événements 41 et 6008 du journal Système et les événements 1000 et 1002 du journal Application, affiche les codes d'arrêt en hexadécimal, classe les programmes qui plantent ou ne répondent plus le plus souvent, et retourne `Unstable`, `ApplicationIssues`, `Unknown` ou `Stable` avec une ligne par constat. Ne garde que le nom et la version des programmes, jamais les chemins. En lecture seule, n'efface jamais un journal.
- Fonction interne `Get-EventLogRecord` : événements d'un fournisseur et d'un ID depuis une date ; « aucun événement » donne un tableau vide, un journal qui ne s'ouvre pas est une erreur.
- `examples/Get-TicketSummary.ps1` écrit une ligne `Crashes` avec le statut et les raisons.
- Page de référence [docs/commands/Get-CrashHistory.md](docs/commands/Get-CrashHistory.fr.md).
- `Export-HelpdeskReport` : deux nouvelles sections, `Restart` (de `Get-PendingReboot` : raisons, les quatre signaux, dernier démarrage et temps de fonctionnement) et `Crashes` (de `Get-CrashHistory` sur 14 jours : constats, les quatre vérifications, les programmes qui plantent ou ne répondent plus le plus souvent et les 20 événements les plus récents). Elles sont incluses par défaut et placées après la section des disques.
- Le script du rapport d'exemple et les captures d'écran montrent les deux nouvelles sections ; nouvelle capture `docs/images/report-crashes-dark.png`, faite uniquement à partir de données fictives.
- Version française (`.fr.md`) de chaque document : README, architecture, les six pages de référence des commandes, exemples, guide de contribution et ce journal, avec des boutons de langue sous chaque titre et un tableau « en un coup d'œil » dans les README. L'aide dans le terminal reste en anglais.

### Modifié

- `Export-HelpdeskReport` écrit six sections par défaut au lieu de quatre. `-Section System, Network, Disk, Software` donne le rapport précédent.
- Manifeste du module : version 1.1.0, et la description cite le redémarrage en attente et l'historique des plantages.
- Le rapport colore les nouveaux mots de statut : `NotRequired`, `Stable` et `Clear` en vert ; `Required`, `Possible`, `ApplicationIssues`, `Pending` et `Found` en orange ; `Unstable` en rouge.

## [1.0.0] - 2026-11-09

Première version stable : les six commandes sont complètes, documentées dans le terminal et dans le dépôt, et leurs noms, paramètres et propriétés de sortie sont désormais stables. Une future modification qui les briserait sera une nouvelle version majeure.

### Ajouté

- Page `Get-Help` complète pour chaque commande publique : types d'entrée et de sortie, notes sur les droits, la portée et les effets de bord, commandes connexes, et un premier lien vers la page de référence pour que `Get-Help <command> -Online` l'ouvre.
- Rubrique d'aide conceptuelle `about_HelpdeskToolkit` (`Get-Help about_HelpdeskToolkit`) : les commandes, ce que chacune modifie, la confidentialité, l'ordre d'un billet type et des notes sur la stratégie d'exécution.
- Dossier [examples](examples/README.fr.md) : `Get-TicketSummary.ps1` (quelques lignes pour les notes du billet, sans numéro de série ni adresses), `Invoke-DiskSpaceTriage.ps1` (santé des disques, aperçu du nettoyage, nettoyage seulement avec `-Clean`), `Export-SoftwareInventory.ps1` (CSV pour Excel) et `New-SampleReport.ps1` (le rapport HTML construit à partir de résultats fictifs).
- Captures d'écran du rapport d'exemple dans les thèmes sombre et clair, générées uniquement à partir de données fictives.
- Tests Pester qui exigent l'aide complète de chaque commande publique, la rubrique about, ainsi que l'aide, `-WhatIf` et le refus d'écraser un fichier des scripts d'exemple. PSScriptAnalyzer vérifie aussi les exemples.
- Lien `ReleaseNotes` dans le manifeste du module.

### Corrigé

- `Get-Help .\Invoke-Tests.ps1` n'affichait que la syntaxe : le bloc d'aide touchait la ligne `#Requires`, donc PowerShell ne le lisait pas comme de l'aide.

### Modifié

- Guide de contribution : les sections qu'une page d'aide doit contenir, et les règles des scripts d'exemple.

## [0.6.0] - 2026-11-08

Rapport HTML pour le billet.

### Ajouté

- `Export-HelpdeskReport` : exécute `Get-SystemReport`, `Test-NetworkHealth`, `Get-DiskHealth` et `Get-InstalledSoftware` sur le poste local et écrit un seul fichier HTML autonome : en-tête avec le poste, le numéro de billet et l'heure, une carte de résumé par section colorée selon le statut, puis les détails. Les sections se choisissent avec `-Section` ; une section en échec est écrite *Not collected* avec la raison et un avertissement. Prend en charge `-WhatIf` (ne collecte et n'écrit rien) et `-Confirm` ; un fichier existant n'est remplacé qu'avec `-Force` ; `-PassThru` retourne le fichier.
- Thèmes sombre et clair qui suivent le système, un sélecteur de thème sans JavaScript et une mise en page d'impression sur papier blanc. Chaque couleur de statut a un rapport de contraste d'au moins 4.5:1, vérifié par un test.
- Fonctions internes `ConvertTo-HtmlText` (texte invariant, caractères de contrôle retirés, encodé en HTML), `Get-ReportStatusLevel` et `ConvertTo-StatusBadge` (un seul niveau de couleur pour `Pass`, `OK` et `Healthy`), `ConvertTo-ReportTable` (tableaux encodés avec badges et barres de pourcentage), `Get-ReportStyleSheet` (CSS intégré) et `ConvertTo-ReportHtml` (la page, avec une Content-Security-Policy qui n'autorise aucun script).
- Tests Pester pour la commande avec des diagnostics simulés sur `TestDrive`, et pour chaque fonction interne avec des résultats fictifs, y compris des valeurs qui tentent d'injecter du HTML.
- Page de référence [docs/commands/Export-HelpdeskReport.md](docs/commands/Export-HelpdeskReport.fr.md).

## [0.5.0] - 2026-11-07

Santé des disques et nettoyage sécuritaire.

### Ajouté

- `Get-DiskHealth` : espace libre de chaque volume fixe local par rapport à deux seuils (`-WarningPercent` 15 et `-CriticalPercent` 5 par défaut), santé et état opérationnel signalés par chaque disque physique (`MSFT_PhysicalDisk`) et, dans une session élevée (administrateur), température, usure, heures de fonctionnement et erreurs non corrigées (`MSFT_StorageReliabilityCounter`). Un statut global (`OK`, `Unknown`, `Warning`, `Critical`) et une ligne par problème.
- `Clear-TempFiles` : supprime les fichiers plus anciens que `-OlderThanDays` (7 par défaut) du dossier temporaire de l'utilisateur courant et, en option, de `C:\Windows\Temp`. Prend en charge `-WhatIf` et `-Confirm` avec un impact `High` : elle demande donc confirmation par défaut. Emplacements fixes seulement, cinq vérifications de sécurité sur le chemin, liens jamais suivis, fichiers en cours d'utilisation ignorés et comptés.
- Fonctions internes `ConvertFrom-StorageCode` (codes de stockage documentés vers du texte), `Get-StorageReliability` (compteurs de fiabilité ou rien), `Get-TempFileCandidate` (parcours de dossiers qui n'entre jamais dans un lien) et `Get-TempLocation` (les dossiers fixes de nettoyage).
- Vues par défaut dans la console pour les résultats de santé des disques, les volumes, les disques physiques et les résultats de nettoyage.
- Tests Pester pour les deux commandes et les quatre fonctions internes ; les tests de nettoyage ne suppriment de vrais fichiers que dans le `TestDrive` de Pester.
- Pages de référence [docs/commands/Get-DiskHealth.md](docs/commands/Get-DiskHealth.fr.md) et [docs/commands/Clear-TempFiles.md](docs/commands/Clear-TempFiles.fr.md).

## [0.4.0] - 2026-11-06

Inventaire des logiciels.

### Ajouté

- `Get-InstalledSoftware` : programmes du poste local lus dans les clés de désinstallation 64 bits, 32 bits (`WOW6432Node`) et de l'utilisateur courant, jamais dans `Win32_Product`. Nom, version, éditeur, date d'installation, portée, architecture, taille estimée, code de produit MSI et commandes de désinstallation dans des objets plats prêts pour `Export-Csv`. Filtre par nom affiché avec caractères génériques et par portée ; les composants système et les mises à jour sont cachés comme dans Programmes et fonctionnalités, sauf avec `-IncludeHidden`.
- Fonction interne `Get-UninstallRegistryEntry` : lit une clé de désinstallation dans une vue explicite 64 bits ou 32 bits du registre, pour qu'un PowerShell 32 bits ne soit pas redirigé.
- Fonction interne `ConvertTo-InstallDate` : lit les dates d'installation comme `20260115` ou `1/15/2026` avec la culture invariante.
- Vue par défaut dans la console pour les logiciels installés.
- Tests Pester pour `Get-InstalledSoftware` avec des listes de registre simulées, pour `Get-UninstallRegistryEntry` sur le lecteur `TestRegistry:` de Pester, et pour `ConvertTo-InstallDate`.
- Page de référence [docs/commands/Get-InstalledSoftware.md](docs/commands/Get-InstalledSoftware.fr.md).

### Corrigé

- La tâche PSScriptAnalyzer du CI échouait sur cinq constats dans les fichiers de test (noms de postes fictifs et fixtures `New-Fake*`). Les deux règles sont désormais exclues pour les tests seulement, avec la raison dans `Tests/PSScriptAnalyzerSettings.psd1`.

### Modifié

- Les GitHub Actions utilisent `actions/checkout@v5` et `actions/upload-artifact@v5`, qui s'exécutent sur Node.js 24.

## [0.3.0] - 2026-11-05

Diagnostic réseau.

### Ajouté

- `Test-NetworkHealth` : les six étapes du runbook de dépannage réseau sur le poste local (lien, adresse IPv4 ou APIPA, passerelle par défaut, adresse IP publique, résolution DNS, port TCP d'un service). Retourne le statut de chaque étape (`Pass`, `Warning`, `Fail`, `Skipped`), la première étape en échec et un diagnostic. Un ping qui échoue alors qu'un test de niveau supérieur réussit est un `Warning`, pas un échec.
- Fonctions internes `Test-IcmpEcho` (classe .NET `Ping`) et `Test-TcpPort` (classe .NET `TcpClient` avec délai d'expiration), identiques dans Windows PowerShell 5.1 et PowerShell 7.
- Vues par défaut dans la console pour les résultats de santé réseau et leurs vérifications.
- Tests Pester pour `Test-NetworkHealth` avec une pile réseau simulée, et tests en boucle locale (loopback) pour les deux fonctions internes.
- Page de référence [docs/commands/Test-NetworkHealth.md](docs/commands/Test-NetworkHealth.fr.md).

## [0.2.0] - 2026-11-04

Première commande publique.

### Ajouté

- `Get-SystemReport` : édition, version et build de Windows, fabricant, modèle, numéro de série, version du micrologiciel, processeurs, mémoire, disques fixes locaux, heure du dernier démarrage et temps de fonctionnement, lus dans cinq classes CIM. Fonctionne sur le poste local sans WinRM et sur des postes à distance par WinRM ; un poste injoignable est signalé par une erreur non bloquante.
- Fonction interne `Format-Uptime` : texte court du temps de fonctionnement comme `12d 4h 7m`.
- `HelpdeskToolkit.Types.ps1xml` : vue par défaut courte dans la console pour les rapports système et les disques.
- Tests Pester pour `Get-SystemReport` avec des classes CIM simulées, et pour `Format-Uptime`.
- Page de référence [docs/commands/Get-SystemReport.md](docs/commands/Get-SystemReport.fr.md).

### Modifié

- Le nom de l'auteur dans la licence, le manifeste et le README est désormais `bazeeza`.
- Les fichiers de types sont extraits avec CRLF et testés comme XML valide.

## [0.1.0] - 2026-11-03

Premier squelette du module : structure, tests et CI, aucune commande publique pour l'instant.

### Ajouté

- Manifeste du module et module racine qui charge `Private` puis `Public` et n'exporte que les commandes publiques.
- Fonction interne `Format-ByteSize` : tailles lisibles en unités binaires avec un point comme séparateur décimal sur chaque poste.
- Tests Pester 5 : manifeste, commandes exportées, aide de chaque commande publique, encodage et syntaxe des fichiers, `Format-ByteSize`.
- `Invoke-Tests.ps1` : PSScriptAnalyzer et Pester avec les mêmes paramètres sur un poste et dans le CI.
- GitHub Actions : PSScriptAnalyzer sous Linux, Pester sous Windows PowerShell 5.1 et PowerShell 7, lint du Markdown et vérification des liens relatifs.
- Documentation : README, architecture et choix de conception, guide de contribution, licence MIT.
