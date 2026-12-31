# Dual Claude · Claude desktop : deux comptes ou plus en parallèle sous Windows

[English](README.md) · [Italiano](README.it.md) · [Español](README.es.md) · [Deutsch](README.de.md) · **Français** · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time)

*Cette traduction a été réalisée avec l'IA. Les corrections sont les bienvenues par pull request.*

Utilisez une **deuxième (ou troisième, ...) application Claude desktop avec un autre compte**, en même temps que l'application principale, sous Windows. Chaque application supplémentaire a son propre dossier de données, son propre bouton dans la barre des tâches et une icône de sa propre couleur. Sans machine virtuelle ni second utilisateur Windows.

> Contournement non officiel proposé par la communauté. Non affilié à Anthropic ni approuvé par Anthropic. Il repose sur un comportement non documenté de l'application et peut cesser de fonctionner après une mise à jour de Claude.

![Un seul PC. Deux Claude.](docs/images/overview.fr.webp)

## Nouveautés de la version 2.5

- **Fenêtre des comptes.** Le raccourci *Dual Claude* affiche tous les comptes du PC : vous pouvez les ouvrir, vous connecter, changer leurs options ou les retirer.
- **Fenêtre du tableau.** Le raccourci *Claude Board* affiche les notes en trois colonnes. Vous pouvez en écrire une, chercher dans toutes ou remettre une tâche à faire.
- **Claude Code vous signale les nouvelles notes** au début d'une session, si vous cochez la case. Une tâche restée en plan redevient libre après deux heures, et une deuxième IA peut vérifier une tâche terminée.
- **Le tableau peut être sur plusieurs PC**, dans un dossier que tous voient.
- **Une deuxième application ChatGPT** avec son propre compte, avec `-App ChatGPT`.
- **Réouverture après une mise à jour** de Claude et **copie des chats Claude Code** du compte principal vers un autre.
- **[background-pills](https://github.com/MarcoDeliaBot/claude-code-background-pills)** en option : une ligne dans Claude Code montre le travail en arrière-plan. wrong-once s'installe maintenant comme plugin si Git est sur le PC, et peut donc aussi arrêter Claude.
- **macOS et Linux**, à titre expérimental. Voir [macOS et Linux](#mac-linux).

## Nouveautés de la version 2.4

- **Fenêtre d'installation.** Double-cliquez sur `Setup.cmd`, cochez ce que vous voulez et cliquez sur Installer. Rouvrez-la pour activer ou désactiver quelque chose. Elle parle les neuf langues de ce guide.
- **D'autres IA sur le tableau.** ChatGPT (Codex), Cursor et d'autres IA du PC peuvent aussi lire et écrire des notes, si vous le permettez. Voir [Tableau commun](#board).
- **Deux skills en option**, communs à vos comptes : [wrong-once](https://github.com/MarcoDeliaBot/wrong-once), qui tient le compte des erreurs déjà faites dans un projet, et [reply-as-page](https://github.com/MarcoDeliaBot/reply-as-page), qui répond par une page. Ils sont désactivés par défaut.

## Nouveautés de la version 2.3

- **Tableau commun en option**, où les comptes Claude du PC se laissent des idées et des tâches. À activer avec `-Board`. Voir [Tableau commun](#board).
- **Les scripts sont maintenant dans `%USERPROFILE%\ClaudeProfiles\app`**, hors d'AppData. Avant, une installation lancée depuis Claude pouvait laisser les raccourcis sur les anciens scripts.

## Nouveautés de la version 2.2

- **Cadre de couleur en option** autour des fenêtres d'un profil, avec son nom sur une petite étiquette : vous voyez ainsi dans quel compte vous écrivez. À activer avec `-Frame`.

## Nouveautés de la version 2.1

- **Les noms d'utilisateur avec des lettres accentuées ou asiatiques fonctionnent.** Avant, les raccourcis ne faisaient rien sur ces PC.
- **Le profil 2 n'est plus confondu avec les profils 20 à 29.**
- **Connexion plus sûre.** Un seul relais écoute à la fois, et les anciens liens sont ignorés.
- **Paramètres, mémoire et historique de Claude Code séparés** pour un profil, en option, avec `-SeparateCode`.
- **Un message d'erreur s'affiche** si Claude ne peut pas démarrer, au lieu de rien. Si Windows refuse de lancer l'application directement, son alias `claude-desktop.exe` est utilisé.

Pour mettre à jour, téléchargez la nouvelle version et relancez `Install.ps1` avec les mêmes options. Le compte reste connecté.

## Nouveautés de la version 2

- **Les extensions fonctionnent dans l'application supplémentaire.** Son dossier de données est désormais `%USERPROFILE%\ClaudeProfiles\claude-2`, hors d'AppData. Avec le dossier de la version 1, dans AppData, des extensions comme Windows-MCP ou Filesystem ne s'installaient pas.
- **Profils numérotés.** `-Number 3` prépare un troisième compte, `-Number 4` un quatrième, et ainsi de suite.
- **Bouton et couleur d'icône propres** à chaque profil : 2 bleu, 3 vert, 4 violet, 5 et plus gris. Votre application principale garde l'icône orange.
- **`Move-ClaudeProfile.ps1`** copie un profil de la version 1 dans le nouveau dossier, pour que le compte reste connecté. Voir [Mise à jour depuis la version 1](#upgrade).

## Les problèmes

Ouvrir une deuxième instance est la partie facile, et c'est expliqué à de nombreux endroits :

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Quand Claude desktop est installé sous forme de paquet MSIX (depuis le Microsoft Store ou avec l'installeur MSIX), trois choses se passent mal ensuite.

### 1. Impossible de se connecter

Avec la connexion Google, le navigateur renvoie le résultat à l'application via un lien `claude://login/...`.

1. Windows ouvre ce lien via l'**enregistrement de protocole du paquet**. Ce chemin ignore `HKCU\Software\Classes\claude` : modifier le registre ne sert donc à rien, et Claude réécrit de toute façon cette clé à chaque démarrage.
2. Le lien démarre donc toujours Claude **sans** votre `--user-data-dir` : il arrive à l'instance **principale**, qui l'ignore.
3. En plus, si votre navigateur est déjà connecté à claude.ai, la page de connexion ne renvoie rien à l'application.

Résultat : la deuxième fenêtre reste bloquée indéfiniment sur l'écran de connexion.

### 2. Les extensions ne s'installent pas

Windows redirige les fichiers qu'une application empaquetée écrit dans AppData vers une copie privée, dans `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`. Avec le dossier de données dans AppData, des extensions comme Windows-MCP ou Filesystem ne s'installent pas dans la deuxième application. La cause probable : l'installeur d'extensions de Claude vérifie l'emplacement réel de son dossier de travail et le refuse s'il se trouve ailleurs. Un dossier de données hors d'AppData n'est pas redirigé, et là les extensions s'installent.

### 3. Un seul bouton pour les deux

Windows regroupe les boutons de la barre des tâches par identifiant d'application, et les deux instances ont le même. Les deux fenêtres se retrouvent sous la même icône orange.

## La solution

- `Watch-ClaudeLogin.ps1` reste à l'écoute pendant quelques minutes du lancement `claude://login/...` effectué par Windows, et démarre l'instance supplémentaire avec **le même lien**. Le verrou d'instance unique d'Electron le transmet à la fenêtre déjà ouverte, qui termine la connexion. Seuls les liens `claude://login/` sont transmis, et les codes à usage unique qu'ils contiennent ne sont jamais journalisés. Vous n'en avez besoin que pour la première connexion (ou après une déconnexion).
- Le dossier de données du profil N est `%USERPROFILE%\ClaudeProfiles\claude-N`, hors d'AppData.
- `Start-ClaudeSecondary.ps1` démarre l'instance, puis donne à ses fenêtres leur propre identifiant d'application (`ClaudeProfiles.ClaudeN`) et leur propre icône. Windows l'oublie quand une fenêtre se ferme, c'est pourquoi le raccourci le réapplique à chaque démarrage. Le fichier de l'icône est lui aussi hors d'AppData : pour les fenêtres d'une application empaquetée, la barre des tâches affiche une icône vide si le fichier est dans AppData.

## Prérequis

- Windows 10/11
- Claude desktop installé sous forme de **paquet MSIX**, depuis le Microsoft Store ou avec l'installeur MSIX. L'application se trouve dans `C:\Program Files\WindowsApps\Claude_...`. Pour vérifier :

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Si une version s'affiche, c'est bon. `SignatureKind` vaut `Store` pour le Microsoft Store et `Developer` pour l'installeur MSIX : les deux fonctionnent. Si rien ne s'affiche, cet outil ne vous concerne pas.
- Windows PowerShell 5.1 (intégré)

## Installation

1. Téléchargez ou clonez ce dépôt. Si vous téléchargez le ZIP, les fichiers se retrouvent dans un dossier nommé `dual-claude-main`.
2. Exécutez dans PowerShell, depuis le dossier qui contient `scripts` :

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

Le plus simple : double-cliquez sur `Setup.cmd` dans le dossier principal, cochez ce que vous voulez et cliquez sur Installer. Avec des options, `Setup.cmd` n'affiche pas la fenêtre.

Cela prépare le profil 2 et crée deux raccourcis, dans le menu Démarrer et sur le Bureau :

| Raccourci | Ce qu'il fait |
|---|---|
| **Claude 2** | Ouvre la deuxième application Claude. À utiliser au quotidien. |
| **Claude 2 - Login** | Ouvre la deuxième application et le relais de connexion pendant 10 minutes. À utiliser uniquement pour se connecter. |

Pour un troisième compte, relancez-le avec `-Number 3` : vous obtenez **Claude 3** et **Claude 3 - Login**.

| Profil | Dossier de données | Icône |
|---|---|---|
| 1 (votre application principale) | inchangé | orange |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | bleue |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | verte |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | violette |
| 5 et plus | `%USERPROFILE%\ClaudeProfiles\claude-N` | grise |

Options : `-Number 3` pour un autre profil, `-Name "Claude Work"` pour changer le nom des raccourcis, `-DataDir "D:\Claude\work"` pour utiliser un autre dossier de données (gardez-le hors d'AppData), `-NoDesktop` pour le menu Démarrer uniquement. L'option `-ProfileName` de la version 1 fonctionne encore, mais remet le dossier de données dans AppData : déconseillé. `-SeparateCode` donne aux sessions Claude Code de ce profil leur propre dossier, `%USERPROFILE%\.claude-N` (vide au départ ; sans cette option, tous les profils partagent `%USERPROFILE%\.claude`). `-Frame` dessine autour des fenêtres un cadre de la couleur du profil, avec son nom. Un processus PowerShell caché reste actif tant que le profil est ouvert. `-Board`, `-OtherAIs`, `-WrongOnce` et `-ReplyAsPage` activent le tableau, le tableau pour d'autres IA et les deux skills pour tous vos comptes. Si vous en omettez une, rien ne change pour elle ; `-WrongOnce:$false` la désactive. Un skill que vous avez installé vous-même n'est jamais remplacé ni supprimé. Avec `-BoardNews`, Claude Code vous dit quelles notes attendent, `-BoardDir "Z:\tableau"` met le tableau dans un autre dossier, `-KeepOpen` rouvre le profil après une mise à jour de l'application, `-BackgroundPills` ajoute ce plugin et `-App ChatGPT` prépare une deuxième application ChatGPT au lieu de Claude. wrong-once nécessite Python 3.9 ou plus récent. Si Git est sur le PC, il s'installe comme plugin et peut aussi arrêter Claude ; sans Git, seules ses instructions sont copiées.

<a id="board"></a>

## Tableau commun

![« Passe cette tâche à Claude 2 » « Lis le tableau » Claude 1, Claude 2, ChatGPT](docs/images/board.fr.webp)

- Installez avec `-Board` pour obtenir le dossier `%USERPROFILE%\ClaudeProfiles\board`. Chaque note est un fichier qui passe de `todo` (à faire) à `taken` (pris) puis à `done` (fait) : deux Claude ne font donc pas la même tâche.
- **Claude Code** connaît le tableau tout seul, dans l'application principale et dans les profils supplémentaires. Dites dans l'un *« passe cette tâche à Claude 1 »*, puis dans l'autre *« lis le tableau »*.
- **Une discussion** a besoin de l'extension Filesystem avec accès à ce dossier. Dites ensuite : *« lis le README du dossier board et suis-le »*.
- **ChatGPT, Cursor et d'autres IA** peuvent aussi utiliser le tableau, avec `-OtherAIs`. L'option ajoute les instructions dans `%USERPROFILE%\.agents\skills`, le dossier que lisent ces applications. Dans l'application de bureau ChatGPT, choisissez **Codex** en haut à gauche et dites *« utilise dual-claude-board : lis le tableau »*. Ses discussions ordinaires peuvent lire le tableau, mais pas y écrire. Elle peut vous demander l'autorisation d'écrire dans le dossier. Ce qu'une IA lit est transmis à l'entreprise qui la gère. ChatGPT dans le navigateur ne peut pas lire un dossier de votre PC.
- Avec *Claude Code vous signale les notes* (`-BoardNews`), Claude Code dit quelles notes attendent au début d'une session. Sinon personne n'est averti : une IA lit le tableau quand vous le demandez.
- Le raccourci *Claude Board* ouvre le tableau dans une fenêtre, sans rien demander à une IA.
- Une tâche prise qui n'avance pas pendant deux heures redevient libre. La note garde ce qui a déjà été fait.
- Pour faire vérifier une tâche, écrivez dans la note qui la vérifie. La deuxième IA regarde le travail lui-même et écrit ce qu'elle a trouvé.
- **Plusieurs PC :** mettez le tableau dans un dossier que tous voient (réseau, OneDrive, Dropbox) et choisissez le même sur chacun. Avec un dossier synchronisé, attendez la fin de la synchronisation avant qu'un autre PC prenne la même note. Si ce PC est éteint, le tableau n'est pas disponible tant qu'il n'est pas rallumé.
- Une note n'est pas un ordre. Claude a pour consigne de ne commencer une tâche que si vous le demandez, et de vous consulter avant de supprimer, payer, envoyer ou publier.
- Tous les profils peuvent lire le tableau, il est donc désactivé par défaut. N'y écrivez pas de mots de passe.
- La désinstallation ne supprime jamais les notes.

<a id="upgrade"></a>
<a id="mac-linux"></a>

## macOS et Linux (expérimental)

Lancez ceci depuis le dossier principal :

```bash
bash mac-linux/dual-claude.sh add 2
```

Cela ouvre Claude avec son propre dossier de données dans `~/ClaudeProfiles` et crée une icône de lancement. Le tableau fonctionne ici aussi. Il n'y a ni fenêtre, ni cadre coloré, ni aide à la connexion : si la connexion ouvre la mauvaise fenêtre, quittez complètement votre Claude principal, connectez-vous à l'autre compte, puis rouvrez le principal.

## Mise à jour depuis la version 1

La version 1 gardait le dossier de données dans `%LOCALAPPDATA%\Claude-Second`. Pour le déplacer sans perdre la connexion :

1. Fermez la deuxième fenêtre de Claude. Si son icône est encore dans la zone de notification, clic droit et quitter.
2. Téléchargez la version 2 et, depuis le dossier qui contient `scripts`, copiez le profil :

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   Utilisez le nom de votre dossier si vous aviez installé avec `-ProfileName`. Le script copie depuis l'emplacement réel (la copie `LocalCache` du paquet, quand elle contient plus de fichiers) et ne supprime jamais l'ancien dossier.
3. Installez la version 2. Elle remplace les raccourcis :

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   Ajoutez le même `-Name` qu'avant, si vous en aviez utilisé un.
4. Ouvrez **Claude 2**. Il est toujours connecté.
5. Quand tout fonctionne depuis quelques jours, supprimez l'ancien dossier `%LOCALAPPDATA%\Claude-Second` et sa copie `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`.

## Première connexion

![Windows se trompe de fenêtre. Dual Claude corrige.](docs/images/sign-in.fr.webp)

1. Dans votre navigateur par défaut, **déconnectez-vous de claude.ai** (vous pourrez vous reconnecter ensuite).
2. Ouvrez **Claude 2 - Login**. Une fenêtre PowerShell réduite se met à l'écoute, et la deuxième fenêtre de Claude s'ouvre.
3. Dans la **deuxième fenêtre de Claude**, cliquez sur **Continuer avec Google** (Continue with Google) ou avec Apple. Vous la reconnaissez parce qu'elle reste sur l'écran de connexion et qu'elle a son propre bouton bleu dans la barre des tâches.
4. Dans le navigateur, choisissez le compte que vous voulez pour la deuxième application.
5. Quand le navigateur demande **« Ouvrir Claude ? »** (Open Claude?), confirmez.
6. La deuxième fenêtre se connecte en quelques secondes. L'écoute s'arrête d'elle-même au bout de 10 minutes.

Ensuite, il suffit d'ouvrir **Claude 2**.

## Si la connexion ne fonctionne pas

Consultez les deux journaux :

- `%TEMP%\claude-secondary-login.log` doit contenir `Forwarded to the secondary instance: claude://login/google-auth`.
- `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` doit contenir `[oauth] obtained new token` juste après.

Causes fréquentes :

- **Pas de ligne « Forwarded » :** le navigateur est encore connecté à claude.ai (déconnectez-vous et réessayez), ou les 10 minutes d'écoute sont écoulées (rouvrez **Claude 2 - Login**).
- **« Forwarded » présent, mais pas de jeton :** le lien était périmé. Le lien de connexion est valable environ 30 minutes et seul le plus récent fonctionne : cliquez à nouveau sur **Continuer avec Google** dans la deuxième fenêtre et recommencez la connexion.

Des lignes `AbortError` peuvent apparaître dans `main.log` juste après la connexion. Elles sont sans conséquence.

## Astuces

- Ouvrez toujours un profil supplémentaire avec son raccourci. Le raccourci donne à sa fenêtre son propre bouton dans la barre des tâches. Ouverte autrement, elle partage le bouton de l'application principale jusqu'à ce que vous la rouvriez avec le raccourci.
- Si vous fermez la deuxième fenêtre avec le X, Claude continue de tourner dans la zone de notification. Rouvrez **Claude 2** pour la faire revenir.
- Pour l'épingler à la barre des tâches : Démarrer → tapez `Claude 2` → clic droit → *Épingler à la barre des tâches* (Pin to taskbar). Windows n'autorise pas les scripts à épingler des éléments.
- Le journal du relais se trouve dans `%TEMP%\claude-secondary-login.log`.

## Désinstallation

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

Ajoutez `-RemoveProfile` pour supprimer aussi les données locales de ce compte (fermez d'abord sa fenêtre). Utilisez les mêmes `-Number`, `-Name` et `-DataDir` qu'à l'installation.

## Limites

- La version 1 a été testée sur deux machines sous Windows 11 (dont une avec une build Insider Preview) et connexion Google, toutes deux avec Claude desktop installé via l'installeur MSIX (`SignatureKind` `Developer`, version 18.35363 sur la première). Sur la deuxième machine, une installation neuve faite en suivant uniquement ce README a fonctionné.
- La version 2 a été testée sur une machine sous Windows 11 avec Claude desktop 19.9903.1 installé via l'installeur MSIX : profils 2 à 11 avec leurs boutons et leurs icônes, Windows-MCP dans le profil 2, et un profil connecté copié dans le nouveau dossier, qui est resté connecté. Le relais de connexion n'a pas été retesté avec la version 2 : seul son dossier de données a changé.
- La version 2.1 est testée automatiquement sur les machines Windows de GitHub avec un substitut de l'application Claude : raccourcis, identifiants de la barre des tâches, relais de connexion, copie et désinstallation. Elle n'a pas encore été testée avec une vraie connexion.
- Le cadre de la version 2.2 est testé de la même façon et a été vérifié sur la vraie application : Windows 11, Claude desktop 20.10192.1, profil 2.
- Le tableau de la version 2.3 : son installation est testée de la même façon. Deux vrais comptes se sont passé une tâche et la réponse, depuis des discussions avec l'extension Windows-MCP (Windows 11, Claude desktop 20.10192.1). Il n'a pas encore été testé dans des sessions Claude Code.
- Version 2.4 : la fenêtre et ses choix sont testés de la même façon, et la fenêtre a été examinée sous Windows 11. L'application de bureau ChatGPT (26.1215, en mode Codex) et Codex CLI 0.160.1 ont chacune pris une note de Claude, fait la tâche et laissé une réponse. Cursor et les autres IA n'ont pas été testés.
- Version 2.5 : chaque nouvelle fonction est testée de la même façon. Sur un vrai PC (Windows 11), ont été vérifiés : l'avis de nouvelles notes avec Claude Code 2.1.358, la vérification par une deuxième IA (Codex CLI 0.180 a trouvé une erreur laissée exprès), l'installation et le retrait de background-pills, les deux fenêtres, une deuxième application ChatGPT à côté de la première, jusqu'à son ouverture, les notes passées entre deux PC dans les deux sens et 199 chats copiés que l'autre compte a chargés. Pas encore testés sur de vraies données : la connexion dans ce deuxième ChatGPT, la réouverture après une vraie mise à jour et la suite d'un chat copié dans l'autre compte. Le script pour macOS et Linux n'a été testé qu'avec un substitut de l'application.
- Cowork dans un profil supplémentaire n'a pas été testé. Des projets similaires signalent qu'il a besoin du dossier de données directement dans `%APPDATA%` et qu'il ne fonctionne que dans un profil à la fois.
- Le paquet du Microsoft Store devrait se comporter de la même façon, mais n'a pas été testé. La connexion Apple devrait suivre le même chemin, mais n'a pas été testée.
- Une installation qui n'est pas un paquet MSIX n'est pas prise en charge.
- L'instance principale et les instances supplémentaires ont une connexion, des paramètres d'application, des extensions et des serveurs MCP séparés. Les paramètres, la mémoire et l'historique de Claude Code sont partagés, sauf si vous installez avec `-SeparateCode`.
- Si Anthropic propose un jour un changement de compte intégré, utilisez-le plutôt.

## Soutenir le projet

Si cet outil vous a fait gagner du temps, vous pouvez [m'offrir un café ☕](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time).

## Licence

[MIT](LICENSE)

Le cadre est adapté de [claude-desktop-multi-account](https://github.com/skippzz/claude-desktop-multi-account) de skippzz (MIT).
