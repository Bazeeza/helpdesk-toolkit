# Contribuer

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](CONTRIBUTING.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](CONTRIBUTING.md)

Merci d'aider à améliorer `HelpdeskToolkit`. Chaque modification passe par une pull request (demande de fusion) et doit réussir le [CI](.github/workflows/ci.yml).

```mermaid
flowchart LR
    CODE["Fonction Public<br/>un fichier par commande"] --> EXP["FunctionsToExport<br/>dans le manifeste"]
    EXP --> TEST["Tests Pester<br/>avec simulations"]
    TEST --> DOCS["Page de la commande<br/>en anglais et en français"]
    DOCS --> LOG["CHANGELOG<br/>section Unreleased"]
    LOG --> LOCAL["Invoke-Tests.ps1<br/>dans Windows PowerShell 5.1"]
    LOCAL --> PR["Pull request"]
    PR --> CI["Vérifications du CI"]

    classDef work fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef check fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class CODE,EXP,TEST,DOCS,LOG work
    class LOCAL,PR,CI check
```

## Avant d'ouvrir une pull request

```powershell
# Once, for the current user only
Install-Module -Name Pester -MinimumVersion 5.2.0 -Scope CurrentUser -SkipPublisherCheck -Force
Install-Module -Name PSScriptAnalyzer -Scope CurrentUser

# Every time: the same checks as the CI
.\Invoke-Tests.ps1
```

Exécutez-le au moins une fois dans **Windows PowerShell 5.1** (`powershell.exe`) : c'est le shell que vise le module.

## Ajouter une commande

1. Créez `HelpdeskToolkit/Public/<Verb>-<Noun>.ps1` contenant une seule fonction du même nom.
2. Ajoutez le nom à `FunctionsToExport` dans `HelpdeskToolkit/HelpdeskToolkit.psd1`.
3. Créez `Tests/Public/<Verb>-<Noun>.Tests.ps1`. Simulez (mock) chaque appel CIM, registre et réseau : les tests doivent réussir sur n'importe quel poste, sans droits d'administrateur et sans lire de vraies données.
4. Créez `docs/commands/<Verb>-<Noun>.md` et sa version française `docs/commands/<Verb>-<Noun>.fr.md` (mêmes sections, mêmes commandes, boutons de langue sous le titre), et ajoutez la commande à la liste `COMMANDS` de [about_HelpdeskToolkit](HelpdeskToolkit/en-US/about_HelpdeskToolkit.help.txt).
5. Ajoutez une ligne à la section `Unreleased` de [CHANGELOG.md](CHANGELOG.md) et de sa version française [CHANGELOG.fr.md](CHANGELOG.fr.md).

`Tests/Module.Tests.ps1` vérifie ensuite automatiquement la nouvelle commande : verbe approuvé, fonction avancée, encodage du fichier et page d'aide complète.

## Ajouter une section au rapport HTML

Une commande de diagnostic peut aussi devenir une section d'`Export-HelpdeskReport`. La version 1.1.0 a ajouté `Restart` et `Crashes` de cette façon :

1. Dans `HelpdeskToolkit/Private/ConvertTo-ReportHtml.ps1`, ajoutez le nom de la section au `ValidateSet` de `-Section`, un paramètre pour le résultat, un titre dans `$titles` (sa position y donne l'ordre de la page), et une branche qui construit le statut, la carte et le corps.
2. Dans `HelpdeskToolkit/Public/Export-HelpdeskReport.ps1`, ajoutez le nom au `ValidateSet`, à la valeur par défaut de `-Section` et à `$order`, appelez la commande avec `-ErrorAction Stop`, et passez son résultat à `ConvertTo-ReportHtml`.
3. Si la commande utilise de nouveaux mots de statut, associez-les dans `HelpdeskToolkit/Private/Get-ReportStatusLevel.ps1`. Un mot non associé s'affiche en gris, jamais en vert.
4. Testez la section avec des résultats fictifs dans `Tests/Private/ConvertTo-ReportHtml.Tests.ps1`, et simulez la commande dans `Tests/Public/Export-HelpdeskReport.Tests.ps1` : sinon, les tests du rapport liraient le poste sur lequel ils tournent.
5. Ajoutez des résultats fictifs à `examples/New-SampleReport.ps1`, puis mettez à jour les captures de `docs/images` à partir de cet exemple seulement.

## Contenu d'une page d'aide complète

`Get-Help <command> -Full` est la première documentation que lit un technicien, souvent sur un poste sans navigateur. Les tests exigent :

| Section | Contenu |
|---|---|
| `.SYNOPSIS` et `.DESCRIPTION` | La question à laquelle répond la commande, d'où viennent les données, ce qu'elle ne fait pas. |
| `.PARAMETER` | Un par paramètre, avec sa valeur par défaut. |
| `.EXAMPLE` | Au moins deux, chacun suivi d'une phrase qui dit ce qu'il fait et quand l'utiliser. |
| `.INPUTS` et `.OUTPUTS` | Le type accepté depuis le pipeline (ou `None`) et le type retourné. |
| `.NOTES` | Modifie-t-elle le poste, quels droits exige-t-elle, fonctionne-t-elle sur un poste à distance. |
| `.LINK` | Le **premier** lien est la page de la commande dans `docs/commands`, pour que `Get-Help <command> -Online` l'ouvre. Les commandes connexes sont liées par leur nom. |

L'aide en commentaires au début d'un script doit être séparée d'une ligne `#Requires` par une ligne vide ; sinon, PowerShell lit les deux comme un seul commentaire et `Get-Help` n'affiche que la syntaxe.

## Ajouter un script d'exemple

Les scripts du dossier [examples](examples/README.fr.md) suivent les mêmes règles d'aide, chargent le module depuis `..\HelpdeskToolkit` et sont listés dans `examples/README.md`. Un script qui écrit un fichier prend en charge `-WhatIf` et ne remplace jamais un fichier sans `-Force`. `Tests/Examples.Tests.ps1` vérifie tout cela.

## Règles pour chaque commande

| Règle | Pourquoi |
|---|---|
| Utiliser un verbe approuvé (`Get-Verb`) | Sinon PowerShell affiche un avertissement à l'importation, et les utilisateurs devinent le nom des commandes à partir du verbe. |
| `[CmdletBinding()]` et aide en commentaires | Donne `-Verbose`, `-ErrorAction` et une page `Get-Help` complète. |
| Retourner des objets, jamais du texte formaté | La sortie peut être filtrée, exportée en CSV et réutilisée par `Export-HelpdeskReport`. |
| En lecture seule, sauf si le nom indique le contraire | Un outil de diagnostic ne doit pas modifier le poste qu'il diagnostique. |
| Toute modification utilise `SupportsShouldProcess` | `-WhatIf` montre ce qui se passerait et `-Confirm` demande d'abord ; appelez `$PSCmdlet.ShouldProcess()` juste avant chaque modification. |
| Pas de `Win32_Product` | L'interroger lance une vérification de cohérence de Windows Installer sur chaque paquet MSI (voir [l'architecture](docs/architecture.fr.md#pourquoi-le-registre-et-non-win32_product)). |
| Syntaxe de Windows PowerShell 5.1 | Pas d'opérateur ternaire `? :`, pas de `??`, pas de `&&` / `\|\|` entre les commandes ; PSScriptAnalyzer le vérifie. |
| Fichiers source en ASCII | Windows PowerShell 5.1 lit mal l'UTF-8 sans marque d'ordre des octets (BOM). |
| Aucune donnée personnelle ou d'entreprise | Aucun vrai nom de poste, nom d'utilisateur, numéro de série ou adresse IP dans le code, les tests, les exemples ou les captures d'écran. Utilisez `PC-EXAMPLE01`, `jdoe`, `192.0.2.10` (plage de documentation). |

## Messages de commit

À l'impératif, en anglais, une modification logique par commit : `Add Get-SystemReport with CIM mocks in tests`, et non `Update files`.

---

**Référence :** [Approved verbs for PowerShell commands (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/scripting/developer/cmdlet/approved-verbs-for-windows-powershell-commands) · [Everything you wanted to know about ShouldProcess (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/scripting/learn/deep-dives/everything-about-shouldprocess) · [Pester documentation](https://pester.dev/docs/quick-start) · [RFC 5737, IPv4 addresses reserved for documentation](https://www.rfc-editor.org/rfc/rfc5737)
