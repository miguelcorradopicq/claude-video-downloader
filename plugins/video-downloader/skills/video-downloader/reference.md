# Téléchargeur de vidéos : cas particuliers

À lire seulement quand le cas simple (lien → lignes `FICHIER`) ne suffit pas. Réponds toujours en français, en une ou deux phrases courtes. Ne refais jamais les commandes yt-dlp ou ffmpeg à la main : tout passe par le script.

## Échecs (ligne `ECHEC : <raison>`)

- **« Outils manquants »**, ou réglages jamais créés : suis le skill `installation` de ce plugin (`/video-downloader:installation`), puis relance le téléchargement.
- **« post réservé aux membres, connexion navigateur nécessaire »** (LinkedIn, Instagram, Facebook) : dis que le site demande d'être connecté et propose d'utiliser la connexion du navigateur. Si l'utilisateur accepte, relance avec `-Navigateur chrome` (ou `edge`, `firefox`, `safari`, `brave`). Sous Windows, Chrome et Edge doivent être fermés pendant le téléchargement ; Firefox fonctionne ouvert. Si ça marche, propose de l'enregistrer par défaut (`-Enregistrer -Navigateur <nom>`).
- **« le site a bloqué yt-dlp »** : mets yt-dlp à jour (`winget upgrade --id yt-dlp.yt-dlp -e` sous Windows, `brew upgrade yt-dlp` sur Mac), puis relance une fois.
- **« pas de sous-titres »** : dis que cette vidéo n'en a pas, donc qu'on ne peut pas en tirer le texte.
- **Autre raison** : redis-la en une phrase. Si elle n'est pas claire, relance une fois avec `-Detail` pour voir la sortie complète. Si l'erreur persiste, propose de la signaler avec `/video-downloader:signaler`.

## Avertissements

- **« ATTENTION : … dépasse encore la limite »** : la vidéo est trop longue pour cette limite ; propose un extrait plus court.
- **« DENO MANQUANT »** : après le téléchargement, lance une fois le script avec `-InstallerOutils`, sans poser de question, et dis-le en une ligne.

## Texte, résumé, transcription

- « donne-moi le texte », « transcription », « sous-titres » → `-Texte`. Le texte est enregistré en `.txt` ; réponds avec la ligne `FICHIER`, comme pour une vidéo.
- « résume cette vidéo », « de quoi ça parle » → `-Texte -Dossier "<dossier temporaire>"` (Windows : `%TEMP%\video-downloader-textes` ; Mac : `$TMPDIR/video-downloader-textes`). Lis le fichier `.txt` de ce dossier, résume en français (idées principales en quelques puces, puis la conclusion), puis supprime le fichier. Ne télécharge pas la vidéo, sauf si l'utilisateur la demande aussi.
- Le texte vient des sous-titres de la vidéo, de la langue d'origine en priorité.

## Autres cas

- « Le lien ne trouve rien » : quand le dossier est dans Google Drive, le lien est une recherche Drive sur le nom du fichier. Drive met environ une minute après la synchronisation pour le trouver : dis de réessayer un peu plus tard. Hors de Drive, le lien ouvre le fichier sur l'ordinateur.

- Garde le lien tel quel : le script nettoie déjà les paramètres de partage LinkedIn et résout les liens courts `lnkd.in`.
- Capture d'écran sans lien : retrouve le post (recherche web sur l'auteur et le texte), dis quelle source tu as utilisée, puis télécharge-le. Si tu ne le trouves pas, demande le lien (« ··· » puis « Copier le lien »).
- Autre limite de taille précise (« moins de 50 Mo ») → `-LimiteMo 50`.

## Comment est faite la version légère (si on te le demande)

Limite de 180 Mo pour WhatsApp, comptée comme Windows l'affiche ; cible 178 Mo. Si la vidéo est déjà en H.264/AAC et sous la limite, elle est copiée sans réencodage. Sinon, le script encode trois extraits de 15 secondes à chaque hauteur (1080, 720, 540, 480, 360) en CRF 28, garde la plus haute qui tient, puis fait un encodage libx264 en deux passes au plus petit du budget et du débit d'un CRF 18 : une vidéo simple n'est jamais gonflée jusqu'à la limite. Même méthode pour Discord (9,5 Mo) et l'e-mail (13,5 Mo) ; quand le budget est très serré, le son passe à 64 kb/s. Pour voir la résolution et la taille d'un fichier, relance avec `-Detail`.
