# WISE - Staff Tool

Plugin [Vencord](https://vencord.dev) pour le staff de WISE : clic droit sur un membre en vocal pour le **téléporter dans ton salon**, puis le **renvoyer dans son salon d'origine**.

Il faut la permission « Déplacer des membres » sur le serveur. Discord ne permet de déplacer que quelqu'un déjà connecté en vocal.

## Installation (staff)

1. Ouvre **PowerShell** (touche Windows, tape « PowerShell », Entrée).
2. Colle cette ligne puis appuie sur Entrée :

```powershell
irm https://raw.githubusercontent.com/wise-tool/wise-staff-tool/main/install.ps1 | iex
```

3. Discord redémarre : c'est prêt. Le plugin est activé d'office.

**Ce que fait cette commande :**

- `irm …/install.ps1` (*Invoke-RestMethod*) télécharge le script d'installation depuis ce dépôt ;
- `| iex` (*Invoke-Expression*) l'exécute aussitôt.

Le script :

1. retrouve le Vencord de ton Discord. S'il n'y en a pas, il lance l'installateur officiel de Vencord : choisis ton Discord dans la liste et valide avec Entrée ;
2. télécharge la dernière version WISE (4 fichiers) depuis les [releases](https://github.com/wise-tool/wise-staff-tool/releases) ;
3. garde une copie de la version officielle de Vencord dans `%APPDATA%\Vencord\dist-officiel` (la première fois seulement) ;
4. remplace les fichiers de Vencord par la version WISE, puis redémarre Discord.

Rien d'autre à installer (ni Git, ni Node.js). Tes réglages et plugins Vencord actuels sont conservés.

## Mises à jour

Elles passent par **le système de mise à jour de Vencord** : Paramètres → Vencord → Mises à jour, ou la notification « Mise à jour disponible ». Tu peux aussi y activer la mise à jour automatique. Une mise à jour apporte à la fois la dernière version du plugin et celle de Vencord.

Si tu réinstalles ou répares Vencord avec l'installateur officiel, le plugin disparaît : relance simplement la commande d'installation.

## Revenir à Vencord standard

Lance l'installateur officiel de Vencord ([vencord.dev](https://vencord.dev)) et choisis « Repair ». La copie de la version officielle reste aussi dans `%APPDATA%\Vencord\dist-officiel`.

## Installation RS (WISE - RS Tool, dépôt privé)

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/wise-tool/wise-staff-tool/main/install.ps1))) -RS
```

**Ce que fait cette commande :** `irm` télécharge le même script, `[scriptblock]::Create(…)` le transforme en bloc exécutable, et `& … -RS` l'exécute **avec l'option `-RS`** (avec `| iex` on ne peut pas passer d'option).

En mode RS, le script installe Git et Node.js si besoin, télécharge Vencord dans `%USERPROFILE%\WISE-Vencord`, y ajoute WISE - RS Tool (connexion GitHub demandée la première fois), reprend les réglages Vencord existants, compile, puis branche Discord dessus. Il faut un compte GitHub invité sur le dépôt `wise-tool/wise-rs-tool`.

### Options du script

À ajouter après `-RS` (ou seules, avec la forme `& ([scriptblock]::Create(…))`) :

| Option | Effet |
|---|---|
| `-RS` | Installe WISE - RS Tool au lieu de WISE - Staff Tool. |
| `-NoRestart` | Ne redémarre pas Discord à la fin. |
| `-InstallDir "C:\chemin"` | RS : dossier où Vencord est compilé (par défaut `%USERPROFILE%\WISE-Vencord`). |
| `-NoInject` | RS : compile sans brancher Discord dessus (pour tester). |

## Fonctionnement

À chaque modification du plugin et toutes les 6 h, GitHub ([workflow `Build`](.github/workflows/build.yml)) compile Vencord avec ce plugin et publie le résultat dans les [releases](https://github.com/wise-tool/wise-staff-tool/releases). Les Vencord installés avec ce script vont chercher leurs mises à jour ici plutôt que chez Vencord.

Quand Vencord sort une nouvelle version, le workflow l'inscrit dans `vencord-version.txt` par un commit « Vencord xxxxxxx » : le numéro de chaque version est toujours un commit de ce dépôt, ce dont le système de mise à jour de Vencord a besoin. Si une compilation échoue, rien n'est publié et le staff garde la version précédente (GitHub t'envoie un e-mail).

## Maintenance (pour l'auteur)

Les commandes `gh` viennent de [GitHub CLI](https://cli.github.com) (déjà installé et connecté sur ton PC).

**Tester une modification sur ton Discord** — dans ton dossier Vencord (celui qui contient `src\userplugins\wiseStaffTool`) :

```powershell
node scripts/build/build.mjs
```

Recompile Vencord avec tes plugins ; appuie ensuite sur Ctrl+R dans Discord pour charger la nouvelle version.

**Publier une modification pour le staff** — dans le dossier du plugin (`src\userplugins\wiseStaffTool`) :

```powershell
git pull
git add -A
git commit -m "Ce qui change, en une phrase"
git push
```

- `git pull` récupère d'abord les commits « Vencord xxxxxxx » ajoutés par GitHub (sinon `git push` est refusé) ;
- `git add -A` prépare toutes tes modifications ;
- `git commit -m "…"` les enregistre avec un message. Ce message apparaît dans la note de version ;
- `git push` les envoie sur GitHub, qui compile et publie la nouvelle version en une minute environ.

Modifier seulement `README.md` ou `install.ps1` ne déclenche pas de compilation (le script est lu directement depuis le dépôt).

**Suivre les compilations :**

```powershell
gh run list --repo wise-tool/wise-staff-tool --limit 5
```

Liste les dernières compilations et leur résultat.

```powershell
gh run watch --repo wise-tool/wise-staff-tool
```

Suit en direct la compilation en cours.

**Relancer une compilation à la main** (par exemple après une panne de GitHub) :

```powershell
gh workflow run Build --repo wise-tool/wise-staff-tool
```

Si la version actuelle est déjà publiée, le workflow ne fait rien.

**Voir les versions publiées :**

```powershell
gh release list --repo wise-tool/wise-staff-tool --limit 10
```

**Annuler la dernière modification** (si elle pose problème au staff) :

```powershell
git revert HEAD
git push
```

`git revert HEAD` crée un nouveau commit qui défait le précédent ; une fois envoyé, GitHub publie une version corrigée et le staff la reçoit par la mise à jour habituelle.

**Mettre à jour ton propre Vencord** (installation compilée) : Paramètres → Vencord → Mises à jour, ou dans ton dossier Vencord :

```powershell
git pull
npx pnpm@12.15.0 install --frozen-lockfile
node scripts/build/build.mjs
```

`git pull` récupère le nouveau code de Vencord, `pnpm install` met à jour ses dépendances (la version de pnpm est celle indiquée dans `package.json` → `packageManager`), puis on recompile. Redémarre Discord ensuite.

## Licence

Vencord est sous licence GPL-3.0-or-later ; ce plugin aussi.
