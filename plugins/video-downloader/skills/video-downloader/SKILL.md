---
name: video-downloader
description: Télécharge une vidéo à partir d'un lien (YouTube, YouTube Shorts, LinkedIn, Facebook, Instagram, TikTok, X/Twitter, Vimeo et la plupart des sites gérés par yt-dlp) et la prépare pour WhatsApp, Discord ou un e-mail (meilleure qualité sous la limite), en qualité maximale, en MP3 (son seul) ou en extrait ; récupère aussi le texte d'une vidéo pour la résumer ou la transcrire. À utiliser dès que l'utilisateur colle un lien vidéo, un lien vers une page ou un post qui contient une vidéo, ou le titre d'une vidéo, même sans rien d'autre, ou dit « télécharge cette vidéo », « pour WhatsApp », « pour Discord », « par mail », « en max », « les deux », « en mp3 », « juste le son », « de 1:20 à 2:05 », « résume cette vidéo », « donne-moi le texte », « transcription », ou envoie une capture d'un post vidéo en demandant de la récupérer.
argument-hint: <lien de la vidéo> [whatsapp | discord | mail | max | les deux | mp3 | de 1:20 à 2:05 | résume | texte]
allowed-tools: PowerShell(powershell *) PowerShell(pwsh *) Bash(powershell *) Bash(pwsh *) WebSearch WebFetch
model: haiku
effort: low
---

# Téléchargeur de vidéos

Lance cette commande, sans rien modifier d'autre que `<LIEN>` et les options, sans pipe ni filtre :

- Windows : `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/video.ps1" "<LIEN>" <options>`
- macOS / Linux : `pwsh -NoProfile -File "${CLAUDE_SKILL_DIR}/scripts/video.ps1" "<LIEN>" <options>`

Délai de la commande : 10 minutes. Plusieurs liens : un lancement par lien.

**Pas de lien direct vers la vidéo** (titre d'une vidéo, page ou article qui en parle, post LinkedIn décrit, capture d'écran) : trouve toi-même le lien (recherche web, en essayant deux ou trois formulations — avec « youtube », avec l'auteur, le titre entre guillemets — ou lecture de la page), vérifie que le résultat correspond bien (même titre, même auteur), puis télécharge sans poser de question. Si après deux ou trois essais tu n'as pas de résultat sûr, demande le lien plutôt que de télécharger une vidéo au hasard (« ··· » puis « Copier le lien »).

## Options

| L'utilisateur dit | Options |
|---|---|
| seulement un lien ou un titre, ou « whatsapp » | aucune (WhatsApp) |
| « max », « qualité max », « original » | `-Mode Max` |
| « max et whatsapp », « les deux » | `-Mode LesDeux` |
| « mp3 », « juste le son », « l'audio » | `-Mode Audio` |
| « pour Discord » | `-Pour Discord` |
| « par mail », « en pièce jointe » | `-Pour Email` |
| « de 1:20 à 2:05 », « à partir de 3:10 » | `-Debut 1:20 -Fin 2:05` (l'un ou l'autre suffit) |
| « mets-la dans <dossier> » | `-Dossier "<dossier>"` |
| « n'ouvre pas l'explorateur » | `-SansOuvrir` |

## Réponse

Si le script affiche une ligne qui commence par `OK :` : **recopie cette ligne, rien d'autre.** L'Explorateur s'ouvre déjà tout seul sur la vidéo. Exemple de réponse complète :

OK : WhatsApp

Si une ligne `ATTENTION` ou `DENO MANQUANT` apparaît aussi, ajoute-la en une phrase.

Pour tout autre cas (ligne `ECHEC`, « Outils manquants », texte, résumé, transcription, capture d'écran sans lien), lis d'abord [reference.md](reference.md) et suis-le.
