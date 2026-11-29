# WISE - Staff Tool

Outil Discord pour le staff de WISE.

## Avant de commencer

Il te faut **l'application Discord** installée sur ton PC Windows (pas la version navigateur). C'est tout : le reste s'installe tout seul.

## Installation

1. **Ouvre PowerShell** : appuie sur la touche Windows, tape `PowerShell`, puis appuie sur Entrée.

2. **Copie cette ligne** (bouton de copie à droite du cadre) :

   ```powershell
   irm https://raw.githubusercontent.com/wise-tool/wise-staff-tool/main/install.ps1 | iex
   ```

3. **Colle-la dans PowerShell** (clic droit dans la fenêtre, ou Ctrl+V) puis appuie sur **Entrée**.

4. **Si une liste de Discord s'affiche** : choisis ton Discord avec les flèches du clavier puis appuie sur **Entrée**. Cette étape n'apparaît que si Vencord n'était pas encore installé.

5. **Attends le message vert** « WISE - Staff Tool est installé et activé ». Discord redémarre tout seul.

C'est terminé : tu peux fermer PowerShell. Tes réglages Discord et Vencord sont conservés.

## Utilisation

Fais un **clic droit sur un membre** connecté en vocal sur le serveur :

- **Téléporter dans mon vocal** : il arrive dans le salon où tu es ;
- **Renvoyer dans …** : il retourne dans le salon où il était.

## Mises à jour

Elles arrivent **par Vencord** : quand une mise à jour est disponible, Vencord affiche une notification. Clique dessus, puis redémarre Discord.

Tu peux aussi vérifier à la main, ou activer la mise à jour automatique, dans Discord : **Paramètres → Vencord → Mises à jour**.

## En cas de problème

| Problème | Solution |
|---|---|
| Les options n'apparaissent pas au clic droit | Vérifie que l'outil est activé : Paramètres → Vencord → Plugins → **WISE - Staff Tool**. Les options n'apparaissent que si le membre est en vocal sur le même serveur que toi, et il faut la permission « Déplacer des membres ». |
| L'outil a disparu après une réinstallation de Vencord | Relance simplement la commande d'installation. |
| Message rouge « Discord (application de bureau) est introuvable » | Installe l'application Discord depuis [discord.com/download](https://discord.com/download), puis relance la commande. |
| Autre message rouge | Fais une capture de la fenêtre PowerShell et envoie-la à un responsable. |
| Discord ne s'est pas rouvert | Ouvre-le normalement. |

Relancer la commande d'installation ne fait jamais de mal : elle remet tout en ordre.

## Désinstaller

Télécharge l'installateur officiel sur [vencord.dev](https://vencord.dev) et choisis **Repair** pour revenir à Vencord normal, ou **Uninstall** pour enlever Vencord.

---

Licence GPL-3.0-or-later, comme [Vencord](https://github.com/Vendicated/Vencord).
