# Exemples

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](README.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](README.md)

| Élément | Contenu |
|---|---|
| Objectif | Des scripts qui combinent les commandes du module pour les billets courants |
| Technologies | Windows PowerShell 5.1 ou ultérieur, module `HelpdeskToolkit` |
| Niveau | Débutant |
| Contenu | 4 scripts : `Get-TicketSummary.ps1`, `Invoke-DiskSpaceTriage.ps1`, `Export-SoftwareInventory.ps1`, `New-SampleReport.ps1` |
| Statut | Module en version 1.1.0 (stable) |
| Lire en premier | [`Get-TicketSummary.ps1`](Get-TicketSummary.ps1) |

Des scripts qui combinent les commandes du module pour les billets courants. Chacun charge le module depuis ce dépôt (`..\HelpdeskToolkit`), a sa propre aide (`Get-Help .\examples\<script>.ps1 -Full`) et est vérifié par PSScriptAnalyzer et Pester comme le module.

| Script | Billet | Modifie le poste ? |
|---|---|---|
| [`Get-TicketSummary.ps1`](Get-TicketSummary.ps1) | Tout billet : quelques lignes pour les notes (système, redémarrage en attente, plantages récents, résultat réseau, problèmes de disque), copiées en option dans le presse-papiers | Non |
| [`Invoke-DiskSpaceTriage.ps1`](Invoke-DiskSpaceTriage.ps1) | « Mon disque est plein » : santé des disques, aperçu du nettoyage, puis nettoyage seulement avec `-Clean` | Seulement avec `-Clean`, après une confirmation |
| [`Export-SoftwareInventory.ps1`](Export-SoftwareInventory.ps1) | « Quelle version est installée ? » : inventaire dans un fichier CSV qui s'ouvre dans Excel | Crée un fichier CSV |
| [`New-SampleReport.ps1`](New-SampleReport.ps1) | Démonstration : le rapport HTML construit à partir de résultats fictifs | Crée un fichier HTML |

```powershell
# From the root of the repository
.\examples\Get-TicketSummary.ps1 -TicketNumber 'INC-0042' -CopyToClipboard
.\examples\Invoke-DiskSpaceTriage.ps1
.\examples\Export-SoftwareInventory.ps1 -Name '*VPN*'
.\examples\New-SampleReport.ps1 -Path "$env:TEMP\sample.html" -Force | Invoke-Item
```

> [!NOTE]
> `Get-TicketSummary.ps1` omet le numéro de série, l'adresse MAC et l'adresse IP : les notes d'un billet sont souvent lues par plus de personnes que ses pièces jointes. L'inventaire CSV et le rapport HTML décrivent le vrai poste : joignez-les au billet seulement.

## Commandes appelées par chaque script

```mermaid
flowchart LR
    TS["Get-TicketSummary.ps1"] --> GSR["Get-SystemReport"]
    TS --> GPR["Get-PendingReboot"]
    TS --> GCH["Get-CrashHistory"]
    TS --> TNH["Test-NetworkHealth"]
    TS --> GDH["Get-DiskHealth"]
    TS --> NOTES["Lignes pour les notes<br/>presse-papiers en option"]
    DT["Invoke-DiskSpaceTriage.ps1"] --> GDH
    DT -->|"-WhatIf, puis seulement avec -Clean"| CTF["Clear-TempFiles"]
    SI["Export-SoftwareInventory.ps1"] --> GIS["Get-InstalledSoftware"]
    SI --> CSV["Un fichier CSV"]
    SR["New-SampleReport.ps1"] -->|"résultats fictifs"| CRH["ConvertTo-ReportHtml<br/>constructeur de page interne"]
    CRH --> HTML["Un fichier HTML"]

    classDef script fill:#070d1c,stroke:#c792ea,color:#ffffff
    classDef cmd fill:#070d1c,stroke:#2b9dff,color:#ffffff
    classDef out fill:#070d1c,stroke:#3fe0a0,color:#ffffff
    class TS,DT,SI,SR script
    class GSR,GPR,GCH,TNH,GDH,CTF,GIS,CRH cmd
    class NOTES,CSV,HTML out
```

## Pourquoi un rapport d'exemple

`Export-HelpdeskReport` lit toujours le poste sur lequel elle s'exécute : un vrai rapport contient donc un vrai numéro de série, une vraie adresse MAC et une vraie liste de programmes. `New-SampleReport.ps1` fournit plutôt des valeurs inventées au même constructeur de page : le nom `PC-EXAMPLE01`, des adresses de documentation de `192.0.2.0/24` ([RFC 5737](https://www.rfc-editor.org/rfc/rfc5737)) et le bloc MAC de documentation `00-00-5E-00-53-xx` ([RFC 7042](https://www.rfc-editor.org/rfc/rfc7042)). Les captures d'écran du [README](../README.fr.md#à-quoi-ressemble-le-rapport) en proviennent.

Le constructeur de page est une fonction interne du module ; le script l'appelle dans la portée du module, ce qui convient à une démonstration, mais pas à des scripts de production.

---

[← Précédent : Architecture du module](../docs/architecture.fr.md) · [Sommaire](../README.fr.md#exemples)
