# Export-HelpdeskReport

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](Export-HelpdeskReport.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](Export-HelpdeskReport.md)

Exécute les diagnostics en lecture seule du module sur l'ordinateur local et les enregistre dans **un seul fichier HTML autonome** à joindre au billet : des cartes de résumé colorées selon l'état, puis le détail de chaque section.

Elle répond à la dernière question d'un billet de premier niveau : *comment transmettre ce que j'ai vérifié, sans dix captures d'écran ?*

> [!NOTE]
> **Points clés**
>
> - Elle ne crée que son fichier HTML : elle prend en charge `-WhatIf` et `-Confirm`, et ne remplace un fichier existant qu'avec `-Force`.
> - `-Section` choisit parmi `System`, `Network`, `Disk`, `Restart`, `Crashes` et `Software` ; `-TicketNumber` ajoute le numéro du billet dans l'en-tête.
> - Un seul fichier autonome : CSS intégré, aucun script, chaque valeur venant de l'ordinateur encodée en HTML.
> - Une section en échec est écrite *Not collected* avec la raison ; `-PassThru` retourne le fichier écrit (`System.IO.FileInfo`).
> - Le rapport contient le numéro de série et les adresses réseau de l'ordinateur : le joindre au billet seulement.

## Syntaxe

```powershell
Export-HelpdeskReport [[-Path] <String>] [-Section <String[]>] [-TicketNumber <String>] [-Force] [-PassThru] [-WhatIf] [-Confirm] [<CommonParameters>]
```

| Paramètre | Type | Par défaut | Description |
|---|---|---|---|
| `-Path` | `String` | `HelpdeskReport-<computer>-<yyyyMMdd-HHmmss>.html` dans le dossier actuel | Fichier à créer, ou dossier existant dans lequel créer le fichier au nom par défaut. Un chemin relatif part de l'emplacement PowerShell actuel. |
| `-Section` | `String[]` | `System`, `Network`, `Disk`, `Restart`, `Crashes`, `Software` | Sections à inclure. Elles apparaissent toujours dans cet ordre. |
| `-TicketNumber` | `String` | aucun | Affiché dans l'en-tête et le titre de la page, par exemple `INC-0042`. Lettres, chiffres et `. _ # -`, jusqu'à 40 caractères. |
| `-Force` | `Switch` | désactivé | Remplace le fichier s'il existe déjà. |
| `-PassThru` | `Switch` | désactivé | Renvoie le fichier écrit (`System.IO.FileInfo`). |
| `-WhatIf` | `Switch` | désactivé | Montre le fichier qui serait écrit. Ne collecte rien, n'écrit rien. |
| `-Confirm` | `Switch` | désactivé | Demande une confirmation avant de collecter et d'écrire le rapport. Répondre non ne collecte rien et n'écrit rien. |

L'aide complète est aussi disponible dans PowerShell : `Get-Help Export-HelpdeskReport -Full`.

## Contenu du rapport

```mermaid
flowchart LR
    CMD["Export-HelpdeskReport"] --> SYS["Get-SystemReport"]
    CMD --> NET["Test-NetworkHealth"]
    CMD --> DSK["Get-DiskHealth"]
    CMD --> RBT["Get-PendingReboot"]
    CMD --> CRH["Get-CrashHistory"]
    CMD --> SW["Get-InstalledSoftware"]
    SYS --> HTML["ConvertTo-ReportHtml<br/>chaque valeur encodée en HTML"]
    NET --> HTML
    DSK --> HTML
    RBT --> HTML
    CRH --> HTML
    SW --> HTML
    HTML --> FILE["Un seul fichier .html<br/>CSS intégré, aucun script"]

    classDef cmd fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef src fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef build fill:#070d1c,stroke:#ffb454,color:#ffffff
    classDef out fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class CMD cmd
    class SYS,NET,DSK,RBT,CRH,SW src
    class HTML build
    class FILE out
```

| Section | Commande | Carte | Détails |
|---|---|---|---|
| Système | [`Get-SystemReport`](Get-SystemReport.fr.md) | Édition de Windows, temps depuis le dernier démarrage et numéro de build | Fabricant, modèle, numéro de série, micrologiciel, version de Windows, processeur, mémoire utilisée, dernier démarrage ; disques locaux avec une barre d'espace libre |
| Réseau | [`Test-NetworkHealth`](Test-NetworkHealth.fr.md) | `Pass`, `Warning` ou `Fail`, et l'étape où le test s'arrête | Diagnostic, les six étapes avec leur état, carte réseau, adresse IPv4, passerelle et serveurs DNS |
| Santé des disques | [`Get-DiskHealth`](Get-DiskHealth.fr.md) | État global et nombre de problèmes | Problèmes, volumes avec barre d'espace libre et état, seuils utilisés, disques physiques avec santé, température et usure quand elles sont disponibles |
| Redémarrage en attente | [`Get-PendingReboot`](Get-PendingReboot.fr.md) | `Required`, `Possible`, `NotRequired` ou `Unknown`, et le temps depuis le dernier démarrage | Raisons, les quatre signaux avec leur état, dernier démarrage et temps de fonctionnement |
| Historique des plantages | [`Get-CrashHistory`](Get-CrashHistory.fr.md) | `Unstable`, `ApplicationIssues`, `Stable` ou `Unknown`, sur les 14 derniers jours | Constats, les quatre vérifications avec leur nombre d'événements, les programmes qui plantent ou ne répondent plus le plus souvent, les 20 événements les plus récents |
| Logiciels installés | [`Get-InstalledSoftware`](Get-InstalledSoftware.fr.md) | Nombre de programmes | Nom, version, éditeur, date d'installation, portée et architecture |

La carte Réseau vaut `Fail` quand une étape a échoué, `Warning` quand aucune étape n'a échoué mais qu'au moins l'une d'elles est un `Warning` (par exemple une passerelle qui ignore le ping ou un serveur DNS muet), et `Pass` sinon.

La carte Redémarrage en attente est orange pour `Required` et `Possible` : un redémarrage est une action à faire, pas une panne. La carte Historique des plantages est rouge pour `Unstable` (l'ordinateur entier a redémarré de façon inattendue) et orange pour `ApplicationIssues` (des programmes isolés ont planté ou cessé de répondre).

### Mise en page

| Partie | Ce qu'elle affiche |
|---|---|
| En-tête | Nom de l'ordinateur, numéro de billet, date et heure avec le décalage UTC |
| Sommaire | Liens vers les sections, quand il y en a deux ou plus |
| Cartes | Une par section, avec une bordure gauche colorée : vert, orange, rouge, gris pour les données manquantes |
| Sections | Les détails ci-dessus ; chaque état est un badge coloré **et** un mot, pour rester lisible aussi en noir et blanc |
| Pied de page | Version du module et rappel que le fichier contient des identifiants de l'ordinateur |

### Thèmes et impression

La page suit le thème de Windows ou du navigateur (`prefers-color-scheme`) : sombre par défaut avec les couleurs de ce projet, clair quand le système est en mode clair. Le bouton **Switch theme** les inverse ; c'est un interrupteur en CSS seulement (`:has()`), il fonctionne donc sans JavaScript, et les navigateurs sans `:has()` gardent le thème du système. L'impression utilise toujours le thème clair et masque l'interrupteur et le sommaire. Chaque couleur d'état a un rapport de contraste d'au moins 4,5:1 sur son arrière-plan (WCAG AA), vérifié par un test.

## Quand une section échoue

Une section qui ne peut pas être collectée n'arrête pas le rapport. La commande :

1. écrit un avertissement qui nomme la section et la raison ;
2. écrit quand même la section, avec un badge gris **Not collected** et le message d'erreur ;
3. écrit les autres sections normalement.

Une erreur sans fin d'exécution d'une commande (par exemple `Get-SystemReport` qui ne peut pas lire une classe CIM) compte aussi comme un échec, car chaque commande est appelée avec `-ErrorAction Stop`. Une liste de programmes vide n'est pas un échec : elle affiche *No program found*.

> [!NOTE]
> Les données manquantes sont affichées comme manquantes, jamais comme saines : un rapport sans sa section disque indique *Not collected*, pas *OK*.

## Sortie

Aucune par défaut, comme `Export-Csv`. Avec `-PassThru`, le `System.IO.FileInfo` du rapport, que l'on peut envoyer par le pipeline à `Invoke-Item` pour l'ouvrir.

Le fichier est en UTF-8 sans marque d'ordre des octets (BOM), comme le déclare la page (`<meta charset="utf-8">`), et pèse environ 24 Ko sur un poste qui compte environ 80 programmes. Avec les six sections de la version 1.1.0, un poste d'environ 50 programmes et 20 plantages récents a donné un fichier d'environ 27 Ko, écrit en 6 secondes environ.

## Exemples

```powershell
# Report with the six sections in the current folder
Export-HelpdeskReport

# On the desktop, with the ticket number, then open it in the default browser
Export-HelpdeskReport -Path "$env:USERPROFILE\Desktop" -TicketNumber 'INC-0042' -PassThru | Invoke-Item

# Only network and disk, for a "slow and disconnected" ticket
Export-HelpdeskReport -Section Network, Disk -Path .\network-and-disk.html

# Only the pending restart and the crash history, for an "it restarts by itself" ticket
Export-HelpdeskReport -Section Restart, Crashes -TicketNumber 'INC-0043'

# Which file would be written? Collects and writes nothing
Export-HelpdeskReport -WhatIf

# Run it on a remote computer, then copy the report back (module copied in C:\Tools)
$session = New-PSSession -ComputerName 'PC-EXAMPLE01'
$report = Invoke-Command -Session $session -ScriptBlock {
    Import-Module -Name 'C:\Tools\HelpdeskToolkit\HelpdeskToolkit.psd1'
    Export-HelpdeskReport -Path $env:TEMP -PassThru
}
Copy-Item -FromSession $session -Path $report.FullName -Destination .\
Remove-PSSession -Session $session
```

## Choix de conception

| Choix | Pourquoi |
|---|---|
| Un seul fichier, CSS intégré, aucun script | Le rapport est ouvert depuis une pièce jointe de billet, un courriel ou une clé USB, souvent hors ligne. Rien à installer, rien de chargé depuis Internet, et rien qu'un filtre de courriel bloquerait. |
| Chaque valeur encodée en HTML | Les noms de programmes, les éditeurs et les messages d'erreur viennent de l'ordinateur : n'importe quel programme d'installation peut écrire `<script>` dans son nom d'affichage. `ConvertTo-HtmlText` encode chaque valeur avec `System.Net.WebUtility.HtmlEncode` et retire les caractères de contrôle, comme le NUL trouvé dans une vraie valeur du registre. |
| Content-Security-Policy dans la page | `default-src 'none'; style-src 'unsafe-inline'` : le navigateur autorise le style intégré et refuse tout script, image, police ou cadre. Une seconde barrière si une valeur échappait un jour à l'encodage. |
| Générateur HTML maison plutôt que `ConvertTo-Html` | `ConvertTo-Html` écrit une page entière à chaque appel, ne peut pas colorer une seule cellule d'état et diffère entre Windows PowerShell 5.1 et PowerShell 7. Quatre petites fonctions privées font le travail, et chacune est testée. |
| `SupportsShouldProcess` | La commande crée un fichier : elle prend donc en charge `-WhatIf` et `-Confirm`, comme `Out-File`. Son impact est `Medium` : elle ne demande pas de confirmation par défaut, car créer un nouveau rapport n'est pas destructif. |
| Aucun écrasement sans `-Force` | Une deuxième exécution ne doit pas remplacer en silence le rapport déjà joint à un billet. Le nom de fichier par défaut contient la date et l'heure : deux exécutions n'entrent donc pas en conflit. |
| `-WhatIf` ne collecte rien | L'aperçu répond à *où irait le fichier ?* en une fraction de seconde, sans les quelques secondes des tests réseau. |
| Une section en échec n'arrête pas le rapport | Le technicien obtient quand même les autres sections, et celle qui manque explique pourquoi. |
| Seulement les 20 plantages les plus récents dans la page | Un poste dont un programme d'arrière-plan plante peut enregistrer des centaines d'événements en deux semaines. Les nombres et les programmes les plus fréquents les résument déjà ; `Get-CrashHistory` garde tous les événements dans son objet. |
| Ordre des sections fixe | Le même rapport se lit toujours de la même façon, quel que soit l'ordre dans lequel `-Section` a été tapé. |
| Ordinateur local seulement | Comme les autres commandes qui lisent des classes locales, elle s'exécute sur un autre ordinateur par la communication à distance PowerShell (voir le dernier exemple). |

## Confidentialité

Le rapport contient le **nom de l'ordinateur, le numéro de série, les adresses MAC et IP et la liste des programmes installés**. Joignez-le au billet ; ne le publiez pas dans un canal public. Les exemples, les tests et la documentation de ce dépôt n'utilisent que des valeurs fictives (`PC-EXAMPLE01`, `192.0.2.0/24`).

## Tests

[`Tests/Public/Export-HelpdeskReport.Tests.ps1`](../../Tests/Public/Export-HelpdeskReport.Tests.ps1) simule les six commandes et n'écrit que dans le `TestDrive` de Pester : les six sections, les résultats de redémarrage et de plantages dans la page, seulement les sections demandées, ordre fixe, une section qui lève une exception et une autre qui écrit une erreur sans fin d'exécution, encodage des valeurs, vérification du numéro de billet, un dossier comme `-Path`, un chemin relatif, un fichier existant conservé sans `-Force` et remplacé avec, un dossier absent, et `-WhatIf` qui ne collecte rien.

Le générateur de page a ses propres tests avec des résultats fictifs : [`ConvertTo-ReportHtml`](../../Tests/Private/ConvertTo-ReportHtml.Tests.ps1), [`ConvertTo-ReportTable`](../../Tests/Private/ConvertTo-ReportTable.Tests.ps1), [`ConvertTo-HtmlText`](../../Tests/Private/ConvertTo-HtmlText.Tests.ps1), [`ConvertTo-StatusBadge`](../../Tests/Private/ConvertTo-StatusBadge.Tests.ps1) et [`Get-ReportStyleSheet`](../../Tests/Private/Get-ReportStyleSheet.Tests.ps1), qui calcule le rapport de contraste WCAG de chaque couleur d'état.

---

**Référence :** [WebUtility.HtmlEncode (Microsoft Learn)](https://learn.microsoft.com/en-us/dotnet/api/system.net.webutility.htmlencode) · [Everything you wanted to know about ShouldProcess (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/scripting/learn/deep-dives/everything-about-shouldprocess) · [Content-Security-Policy (MDN)](https://developer.mozilla.org/en-US/docs/Web/HTTP/Headers/Content-Security-Policy) · [prefers-color-scheme (MDN)](https://developer.mozilla.org/en-US/docs/Web/CSS/@media/prefers-color-scheme) · [Contrast minimum, WCAG 2.2 (W3C)](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html)

---

[← Précédent : Clear-TempFiles](Clear-TempFiles.fr.md) · [Sommaire](../../README.fr.md#commandes) · [Suivant : Architecture du module →](../architecture.fr.md)
