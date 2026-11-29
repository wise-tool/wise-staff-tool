# WISE - Staff Tool

Plugin [Vencord](https://vencord.dev) pour le staff de WISE : clic droit sur un membre en vocal pour le **téléporter dans ton salon**, puis le **renvoyer dans son salon d'origine**.

Il faut la permission « Déplacer des membres » sur le serveur. Discord ne permet de déplacer que quelqu'un déjà connecté en vocal.

## Installation

1. Ouvre **PowerShell** (touche Windows, tape « PowerShell », Entrée).
2. Colle cette ligne puis appuie sur Entrée :

```powershell
irm https://raw.githubusercontent.com/wise-tool/wise-staff-tool/main/install.ps1 | iex
```

3. Discord redémarre : c'est prêt. Le plugin est activé d'office.

Tu n'as rien d'autre à installer. Si Vencord n'est pas encore installé, le script lance l'installateur officiel : choisis ton Discord dans la liste et valide avec Entrée. Tes réglages et plugins Vencord actuels sont conservés.

## Mises à jour

Elles passent par **le système de mise à jour de Vencord** : Paramètres → Vencord → Mises à jour, ou la notification « Mise à jour disponible ». Tu peux aussi y activer la mise à jour automatique. Une mise à jour apporte à la fois la dernière version du plugin et celle de Vencord.

Si tu réinstalles ou répares Vencord avec l'installateur officiel, le plugin disparaît : relance simplement la commande d'installation.

## Revenir à Vencord standard

Le script garde une copie de la version officielle dans `%APPDATA%\Vencord\dist-officiel`. Pour revenir en arrière, lance l'installateur officiel de Vencord et choisis « Repair ».

## Pour l'équipe RS

Les RS installent WISE - RS Tool (dépôt privé) avec :

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/wise-tool/wise-staff-tool/main/install.ps1))) -RS
```

## Fonctionnement

À chaque modification du plugin et toutes les 6 h, GitHub compile Vencord avec ce plugin et publie le résultat dans les [releases](https://github.com/wise-tool/wise-staff-tool/releases). Les clients installés vont chercher leurs mises à jour ici plutôt que chez Vencord.

Vencord est sous licence GPL-3.0-or-later ; ce plugin aussi.
