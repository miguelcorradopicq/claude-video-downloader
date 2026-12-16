---
name: video-downloader
description: Télécharge une vidéo à partir d'un lien (YouTube, YouTube Shorts, LinkedIn, Facebook, Instagram, TikTok, X/Twitter, Vimeo et la plupart des sites gérés par yt-dlp) et la prépare pour WhatsApp, Discord ou un e-mail (meilleure qualité sous la limite), en qualité maximale, en MP3 (son seul) ou en extrait ; récupère aussi le texte d'une vidéo pour la résumer ou la transcrire. À utiliser dès que l'utilisateur colle un lien vidéo, même sans rien d'autre, ou dit « télécharge cette vidéo », « pour WhatsApp », « pour Discord », « par mail », « en max », « les deux », « en mp3 », « juste le son », « de 1:20 à 2:05 », « résume cette vidéo », « donne-moi le texte », « transcription », ou envoie une capture d'un post vidéo en demandant de la récupérer.
argument-hint: <lien de la vidéo> [whatsapp | discord | mail | max | les deux | mp3 | de 1:20 à 2:05 | résume | texte]
allowed-tools: PowerShell(powershell *) PowerShell(pwsh *) Bash(powershell *) Bash(pwsh *)
model: haiku
effort: low
---

# Téléchargeur de vidéos

Lance cette commande, sans rien modifier d'autre que `<LIEN>` et les options, sans pipe ni filtre :

- Windows : `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/video.ps1" "<LIEN>" <options>`
- macOS / Linux : `pwsh -NoProfile -File "${CLAUDE_SKILL_DIR}/scripts/video.ps1" "<LIEN>" <options>`

Délai de la commande : 10 minutes. Plusieurs liens : un lancement par lien.

## Options

| L'utilisateur dit | Options |
|---|---|
| seulement un lien, ou « whatsapp » | aucune |
| « max », « qualité max », « original » | `-Mode Max` |
| « max et whatsapp », « les deux » | `-Mode LesDeux` |
| « mp3 », « juste le son », « l'audio » | `-Mode Audio` |
| « pour Discord » | `-Pour Discord` |
| « par mail », « en pièce jointe » | `-Pour Email` |
| « de 1:20 à 2:05 », « à partir de 3:10 » | `-Debut 1:20 -Fin 2:05` (l'un ou l'autre suffit) |
| « mets-la dans <dossier> » | `-Dossier "<dossier>"` |

## Réponse

Si le script affiche une ou plusieurs lignes `FICHIER : [...](...)` : **recopie-les telles quelles, sans le mot `FICHIER`, une par ligne, et rien d'autre.** Exemple de réponse complète :

[WhatsApp](https://drive.google.com/drive/search?q=title%3A%22aZbQfCeoOKE%5D%20-%20WhatsApp%22)

Si une ligne `ATTENTION` ou `DENO MANQUANT` apparaît aussi, ajoute-la en une phrase.

Pour tout autre cas (ligne `ECHEC`, « Outils manquants », texte, résumé, transcription, capture d'écran sans lien), lis d'abord [reference.md](reference.md) et suis-le.
