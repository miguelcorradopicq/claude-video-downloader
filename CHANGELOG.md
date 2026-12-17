# Historique des versions

Chaque envoi sur GitHub est une nouvelle version : les utilisateurs la reçoivent automatiquement au démarrage suivant de l'application Claude.

## 2026-12-17

- **Limite WhatsApp portée à 180 Mo** (au lieu de 178) : la version WhatsApp peut remplir toute la limite de WhatsApp. Une vidéo simple n'est toujours pas gonflée pour autant.

- **Plus de lien dans la réponse** : Claude répond juste « OK : WhatsApp » (ou « OK : Max », « OK : Max + WhatsApp », « OK : MP3 », « OK : extrait WhatsApp »). L'Explorateur s'ouvre déjà sur la vidéo ; le lien faisait apparaître un message d'erreur dans l'application Claude. Si l'Explorateur ne s'ouvre pas, la réponse donne le dossier en texte.
- La vidéo reste mieux sélectionnée dans l'Explorateur juste après le téléchargement.
- **Sélection fiable même en retéléchargeant** : quand tu retélécharges une vidéo déjà présente dans un dossier Google Drive, l'Explorateur garde bien la vidéo sélectionnée (avant, la sélection se perdait au rafraîchissement du dossier).
- Quand tu donnes un titre sans lien, Claude essaie plusieurs recherches et vérifie que la vidéo correspond avant de la télécharger ; sinon il demande le lien.

## 2026-12-16

- **L'Explorateur s'ouvre tout seul sur la vidéo** : dès que la vidéo est prête, l'Explorateur de fichiers (Finder sur Mac) s'ouvre avec le fichier sélectionné, sans attendre Google Drive. Si une fenêtre est déjà ouverte sur ce dossier, le fichier y est sélectionné : plusieurs vidéos à la suite n'ouvrent pas plusieurs fenêtres. Pour le couper : « mets dans mes réglages de ne plus ouvrir l'explorateur ».

- **Le lien ouvre le dossier de la vidéo dans l'Explorateur** : la réponse est un seul lien court (« WhatsApp », « Max » ou « MP3 ») ; un clic ouvre le dossier où la vidéo vient d'être enregistrée (Finder sur Mac). Remplace le lien de recherche Google Drive ajouté plus tôt le même jour.
- **Un titre ou une page suffit** : sans lien direct vers la vidéo (titre, article, post LinkedIn, capture), Claude cherche lui-même le lien puis télécharge, en WhatsApp sauf si tu dis « max ».
- Lien court qui ouvrait une recherche Google Drive (remplacé, voir plus haut).

## 2026-12-15

- **Réponse réduite au lien de la vidéo** : une fois la vidéo prête, Claude répond seulement avec un lien cliquable (un par fichier si tu demandes les deux versions).
- **Plus rapide et plus économique** : pour un téléchargement, Claude passe tout seul sur le modèle Haiku en effort bas, ce qui suffit pour lancer l'outil.
- En cas d'échec, une seule phrase claire (par exemple « post réservé aux membres, connexion navigateur nécessaire ») au lieu d'un message technique.

## 2026-12-03 (4)

- **Versions WhatsApp, Discord et e-mail plus nettes** : quand une vidéo doit être réduite, l'outil garde plus souvent une résolution plus haute (par exemple 720p au lieu de 540p), pour la même taille de fichier. La préparation peut être un peu plus longue.

## 2026-12-03 (3)

- **Réponse plus courte** : une fois la vidéo téléchargée, Claude répond seulement avec un lien vers le dossier. Demande-lui la taille ou la résolution si tu en as besoin.
- Gain du ffmpeg natif sur PC ARM corrigé : environ 2 fois plus rapide, et non 5.

## 2026-12-03 (2)

- **Noms de fichiers distincts** : le nom finit maintenant toujours par la version (« - WhatsApp », « - Discord », « - Email » ou « - Max »). Avant, demander la même vidéo en WhatsApp puis en Max remplaçait le premier fichier par le second.

## 2026-12-03

- **ffmpeg natif sur PC ARM** (Snapdragon) : l'installation prend maintenant le build ffmpeg de yt-dlp, en ARM64 sur les PC ARM et en x64 sinon. L'ancien n'existait qu'en x64 et tournait en émulation : sur un Snapdragon X Elite, l'encodage va environ 2 fois plus vite.
- Les ordinateurs où ffmpeg est déjà installé ne changent pas. Sur un PC ARM qui a encore l'ancien, `/video-downloader:installation` le signale et propose de le remplacer.

## 2026-11-27 (2)

- Page d'installation refaite en noir et blanc, avec les réglages exacts de la session (Code, This computer, Sonnet, Medium, Auto), une étape pour vérifier les mises à jour automatiques et une rubrique « Si ça bloque ».
- Si le mode Auto empêche Claude d'activer les mises à jour automatiques, il donne maintenant les étapes à suivre dans `/plugin` au lieu de demander de modifier un fichier.

## 2026-11-27

- **MP3** : « en mp3 » ou « juste le son » garde seulement l'audio.
- **Extrait** : « de 1:20 à 2:05 » ne garde que ce passage, coupé à l'image près, avec n'importe quelle version.
- **Résumé et texte** : « résume cette vidéo » donne un résumé sans télécharger la vidéo ; « donne-moi le texte » enregistre la transcription (tirée des sous-titres) dans un fichier `.txt`.
- **Discord et e-mail** : « pour Discord » (9,5 Mo) ou « par mail » (13,5 Mo, accepté par Gmail et Outlook), avec la même méthode que la version WhatsApp. Le son passe à 64 kb/s quand la limite est très serrée.
- **yt-dlp à jour tout seul** : vérification une fois par semaine, pour éviter les pannes quand YouTube change.
- Avertissement si une version légère dépasse encore sa limite (vidéo trop longue) : Claude propose alors un extrait.

## 2026-11-25 (4)

- YouTube : l'installation ajoute **deno**, le moteur JavaScript dont yt-dlp a besoin pour récupérer tous les formats. Si tu avais déjà installé l'outil, Claude l'ajoute tout seul au prochain téléchargement.
- Installation : la commande `claude` de l'application est aussi cherchée sous `%LOCALAPPDATA%\Claude-Data\`, où les versions récentes de l'application la rangent sous Windows.

## 2026-11-25 (3)

- Le dépôt passe sur le compte GitHub `miguelcorradopicq` : tous les liens sont mis à jour. Si tu avais installé l'ancienne version, réinstalle avec le message du README.
- Nouveau fichier `MAINTENANCE.md` : règles et fonctionnement pour reprendre le projet.

## 2026-11-25 (2)

- Tout passe en français : skills, messages du script, documentation.
- Installation entièrement automatique : un seul message à coller dans Claude (voir README), qui installe le plugin, yt-dlp, ffmpeg et active les mises à jour automatiques.
- Nouveaux skills : `installation`, `reglages`, `signaler`.
- Nouveau réglage « Navigateur » pour les posts réservés aux membres (LinkedIn, Instagram, Facebook).
- Le script installe lui-même les outils manquants (`-InstallerOutils`).
- Modèles de tickets en français pour les problèmes et les idées.

## 2026-11-25 (1)

- Première version : téléchargement d'une vidéo à partir d'un lien, version WhatsApp (meilleure qualité sous 180 Mo) ou Max.
