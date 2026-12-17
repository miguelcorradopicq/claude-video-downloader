<#
.SYNOPSIS
  Télécharge une vidéo (yt-dlp) et la prépare : version légère (WhatsApp, Discord, e-mail), version Max,
  son seul en MP3, extrait, ou texte des sous-titres.

.DESCRIPTION
  Compatible Windows PowerShell 5.1 et PowerShell 7 (Windows, macOS, Linux). Nécessite yt-dlp, ffmpeg et ffprobe
  (et deno, moteur JavaScript dont yt-dlp a besoin pour YouTube).

  Version légère (Mode WhatsApp, avec -Pour WhatsApp|Discord|Email) : la meilleure qualité possible sous la limite,
  sans jamais gonfler le fichier.
    1. Déjà en H.264/AAC et sous la limite -> simple copie (remux), aucune perte.
    2. Sinon, le script MESURE la vidéo : trois extraits de 15 s encodés en CRF 28 à chaque hauteur
       (1080, 720, 540, 480, 360 sur le petit côté) ; il garde la plus haute qui tient.
    3. Encodage final en 2 passes au plus petit de (budget, débit d'un CRF 18).
    Limites : WhatsApp 180 Mo (réglage LimiteMo), Discord 9,5 Mo, e-mail 13,5 Mo (Gmail 25 Mo et Outlook 20 Mo,
    encodage de la pièce jointe compris). -LimiteMo force une autre limite.
  Version Max : le meilleur fichier fourni par le site, sans réencodage.
  LesDeux : la version Max et la version légère.
  Le nom du fichier finit toujours par la version (« - Max », « - WhatsApp », « - Discord », « - Email ») :
  demander une autre version de la même vidéo n'écrase jamais la précédente.
  Audio : le son seul, en MP3 (VBR qualité 2, environ 190 kb/s).
  Extrait : -Debut 1:20 -Fin 2:05 (l'un ou l'autre suffit) coupe avant de préparer la version demandée.
  Texte : -Texte enregistre le texte des sous-titres (langue d'origine, sinon français, sinon anglais) dans un .txt.

  Sortie : en cas de succès, une seule ligne « OK : <versions> » (par exemple « OK : Max + WhatsApp »), sans lien ;
  si l'Explorateur ne s'ouvre pas, « OK : <versions>, dans <dossier> ». En cas d'échec, une ligne « ECHEC : <raison courte> ». Les avertissements utiles
  (ATTENTION, DENO MANQUANT) restent affichés. -Detail affiche tout (yt-dlp, ffmpeg, résolution, taille, dossier).
  Après un succès, l'Explorateur (Finder sur Mac) s'ouvre avec le fichier sélectionné, sans attendre ; une fenêtre
  déjà ouverte sur le dossier est réutilisée. Désactivable : -SansOuvrir, ou -Enregistrer -SansOuvrir.

  yt-dlp est mis à jour automatiquement une fois par semaine (winget ou Homebrew), au premier téléchargement.

  Réglages (dossier, version par défaut, limite WhatsApp, navigateur) : ~/.video-downloader.json,
  créés ou modifiés avec -Enregistrer.

.EXAMPLE
  ./video.ps1 "https://youtu.be/xxxx"
  ./video.ps1 "https://youtu.be/xxxx" -Mode Max
  ./video.ps1 "https://youtu.be/xxxx" -Mode Audio
  ./video.ps1 "https://youtu.be/xxxx" -Debut 1:20 -Fin 2:05
  ./video.ps1 "https://youtu.be/xxxx" -Pour Discord
  ./video.ps1 "https://youtu.be/xxxx" -Texte
  ./video.ps1 -Enregistrer -Dossier "D:\Vidéos" -Mode WhatsApp
  ./video.ps1 -Reglages
  ./video.ps1 -Verifier
  ./video.ps1 -InstallerOutils
#>
param(
  [Parameter(Position = 0)][string]$Source,
  [ValidateSet('WhatsApp', 'Max', 'LesDeux', 'Audio')][string]$Mode,
  [ValidateSet('WhatsApp', 'Discord', 'Email')][string]$Pour = 'WhatsApp', # destination de la version légère
  [string]$Debut,          # début de l'extrait : 80, 1:20 ou 1:02:03
  [string]$Fin,            # fin de l'extrait
  [switch]$Texte,          # récupérer le texte des sous-titres au lieu de la vidéo
  [string]$Dossier,
  [double]$LimiteMo = 0,
  [string]$Navigateur,     # navigateur dont on reprend la connexion : chrome, edge, firefox, safari, brave
  [switch]$SansNavigateur, # avec -Enregistrer : ne plus utiliser de navigateur par défaut
  [switch]$SansOuvrir,     # ne pas ouvrir l'Explorateur sur le fichier (avec -Enregistrer : par défaut)
  [switch]$Ouvrir,         # ouvrir l'Explorateur sur le fichier (avec -Enregistrer : par défaut)
  [int]$CrfPlancher = 28,  # seuil mesuré (VMAF, voir MAINTENANCE.md) : au-delà, la résolution inférieure est aussi bonne ou meilleure
  [int]$CrfPlafond = 18,   # qualité « transparente » : au-delà, inutile de dépenser des octets
  [switch]$Enregistrer,
  [switch]$Reglages,
  [switch]$Verifier,
  [switch]$InstallerOutils,
  [switch]$Detail          # sortie complète, pour un diagnostic
)
# Toute erreur finit en une seule ligne lisible (les blocs finally s'exécutent avant).
trap {
  Write-Host "ECHEC : $($_.Exception.Message)"
  if ($Detail) { Write-Host $_.InvocationInfo.PositionMessage }
  exit 1
}
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }
$surWindows = ($PSVersionTable.PSEdition -eq 'Desktop') -or $IsWindows
$surMac = (-not $surWindows) -and $IsMacOS
$nulDev = if ($surWindows) { 'NUL' } else { '/dev/null' }
$maison = [Environment]::GetFolderPath('UserProfile')
$cheminReglages = Join-Path $maison '.video-downloader.json'
$invariant = [Globalization.CultureInfo]::InvariantCulture

# --- Réglages ---------------------------------------------------------------
$cfg = [pscustomobject]@{ Dossier = (Join-Path $maison 'Downloads'); Mode = 'WhatsApp'; LimiteMo = 180; Navigateur = ''; OuvrirExplorateur = $true }
$existe = Test-Path -LiteralPath $cheminReglages
if ($existe) {
  $lu = Get-Content -LiteralPath $cheminReglages -Raw -Encoding UTF8 | ConvertFrom-Json
  if ($lu.OutDir) { $cfg.Dossier = $lu.OutDir }        # ancien format
  if ($lu.TargetMiB) { $cfg.LimiteMo = $lu.TargetMiB }  # ancien format
  foreach ($k in 'Dossier', 'Mode', 'LimiteMo', 'Navigateur', 'OuvrirExplorateur') { if ($null -ne $lu.$k -and "$($lu.$k)" -ne '') { $cfg.$k = $lu.$k } }
  if ($cfg.Mode -eq 'Both') { $cfg.Mode = 'LesDeux' }
}
function Show-Reglages {
  Write-Host ("REGLAGES : {0} ({1})" -f $cheminReglages, $(if (Test-Path -LiteralPath $cheminReglages) { 'enregistrés' } else { 'pas encore créés, valeurs par défaut' }))
  Write-Host ("  Dossier    : {0}" -f $cfg.Dossier)
  Write-Host ("  Mode       : {0}" -f $cfg.Mode)
  Write-Host ("  LimiteMo   : {0}" -f $cfg.LimiteMo)
  Write-Host ("  Navigateur : {0}" -f $(if ($cfg.Navigateur) { $cfg.Navigateur } else { '(aucun)' }))
  Write-Host ("  OuvrirExplorateur : {0}" -f $(if ($cfg.OuvrirExplorateur) { 'oui' } else { 'non' }))
}
if ($Enregistrer) {
  if ($Dossier) { $cfg.Dossier = $Dossier }
  if ($Mode) { $cfg.Mode = $Mode }
  if ($LimiteMo -gt 0) { $cfg.LimiteMo = $LimiteMo }
  if ($Navigateur) { $cfg.Navigateur = $Navigateur }
  if ($SansNavigateur) { $cfg.Navigateur = '' }
  if ($SansOuvrir) { $cfg.OuvrirExplorateur = $false }
  if ($Ouvrir) { $cfg.OuvrirExplorateur = $true }
  New-Item -ItemType Directory -Force -Path $cfg.Dossier | Out-Null
  [IO.File]::WriteAllText($cheminReglages, ($cfg | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))
  Write-Host 'REGLAGES enregistrés.'
  Show-Reglages
  if (-not $Source) { return }
}
if ($Reglages) { Show-Reglages; return }

function Write-Detail([string]$texte) { if ($Detail) { Write-Host $texte } }

# --- Outils -----------------------------------------------------------------
function Update-Path {
  if ($surWindows) {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
  } elseif (Test-Path '/opt/homebrew/bin') { $env:PATH = "/opt/homebrew/bin:/usr/local/bin:$env:PATH" }
}
# deno : moteur JavaScript dont yt-dlp a besoin pour YouTube (sans lui, certains formats manquent ou échouent).
# Il est installé avec les autres outils, mais son absence ne bloque pas un téléchargement.
function Get-Manquants([switch]$AvecDeno) {
  $outils = @('yt-dlp', 'ffmpeg', 'ffprobe'); if ($AvecDeno) { $outils += 'deno' }
  $outils | Where-Object { -not (Get-Command $_ -ErrorAction SilentlyContinue) }
}
# Architecture du PC, lue dans le registre : juste même si PowerShell tourne en émulation x64.
function Get-ArchWindows {
  if ((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment').PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }
}
# Vrai si un ffmpeg x64 tourne en émulation sur un PC ARM (encodage environ 2 fois plus lent).
function Test-FfmpegEmule {
  if (-not $surWindows -or (Get-ArchWindows) -ne 'arm64') { return $false }
  $c = Get-Command ffmpeg -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if (-not $c) { return $false }
  (Get-MachinePE $c.Source) -eq 0x8664
}
# Architecture d'un .exe d'après son en-tête PE : 0x8664 = x64, 0xAA64 = ARM64, 0 = illisible.
function Get-MachinePE([string]$chemin) {
  try {
    $flux = [IO.File]::Open($chemin, 'Open', 'Read', 'ReadWrite')
    try {
      $lecteur = New-Object IO.BinaryReader $flux
      $flux.Position = 0x3C; $flux.Position = $lecteur.ReadInt32() + 4
      [int]$lecteur.ReadUInt16()
    } finally { $flux.Dispose() }
  } catch { 0 }
}
function Show-FfmpegEmule {
  if (Test-FfmpegEmule) { Write-Host "FFMPEG EMULE : ce PC est ARM mais ffmpeg est en x64 ($((Get-Command ffmpeg).Source)). Tout fonctionne, mais l'encodage est environ 2 fois plus lent. Le skill « installation » explique comment le remplacer." }
}
# yt-dlp doit suivre les changements des sites : mise à jour au plus une fois par semaine.
function Update-YtDlp {
  $marque = Join-Path $maison '.video-downloader-maj'
  if ((Test-Path -LiteralPath $marque) -and ((Get-Date) - (Get-Item -LiteralPath $marque).LastWriteTime).TotalDays -lt 7) { return }
  [IO.File]::WriteAllText($marque, (Get-Date -Format s))
  try {
    if ($surWindows -and (Get-Command winget -ErrorAction SilentlyContinue)) {
      winget upgrade --id yt-dlp.yt-dlp -e --silent --accept-source-agreements --accept-package-agreements | Out-Null
    } elseif ($surMac -and (Get-Command brew -ErrorAction SilentlyContinue)) { brew upgrade yt-dlp | Out-Null }
    Write-Detail "MISE A JOUR : yt-dlp vérifié (version $(& yt-dlp --version))"
  } catch { Write-Detail "MISE A JOUR : yt-dlp n'a pas pu être vérifié, on continue." }
}
Update-Path
if ($InstallerOutils) {
  $m = Get-Manquants -AvecDeno
  if (-not $m) { Write-Host 'OUTILS OK : yt-dlp, ffmpeg, ffprobe et deno sont déjà installés.' }
  elseif ($surWindows) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { throw "winget est introuvable. Installe « App Installer » depuis le Microsoft Store, puis relance." }
    if ($m -contains 'yt-dlp') { winget install --id yt-dlp.yt-dlp -e --silent --accept-source-agreements --accept-package-agreements | Out-Host }
    # Build ffmpeg de yt-dlp : natif sur les PC ARM (Gyan.FFmpeg n'existe qu'en x64).
    if ($m -contains 'ffmpeg' -or $m -contains 'ffprobe') { winget install --id yt-dlp.FFmpeg -e --architecture (Get-ArchWindows) --silent --accept-source-agreements --accept-package-agreements | Out-Host }
    if ($m -contains 'deno') { winget install --id DenoLand.Deno -e --silent --accept-source-agreements --accept-package-agreements | Out-Host }
  } elseif ($surMac) {
    if (-not (Get-Command brew -ErrorAction SilentlyContinue)) { throw "Homebrew est introuvable. Installe-le depuis https://brew.sh, puis relance." }
    brew install yt-dlp ffmpeg deno | Out-Host
  } else { throw "Installe yt-dlp, ffmpeg et deno avec le gestionnaire de paquets de ta distribution." }
  Update-Path
  $m = Get-Manquants -AvecDeno
  if ($m) { Write-Host "OUTILS MANQUANTS après installation : $($m -join ', '). Ferme et rouvre l'application Claude, puis relance -Verifier." }
  else { Write-Host 'OUTILS OK : yt-dlp, ffmpeg, ffprobe et deno sont installés.' }
  Show-FfmpegEmule
  return
}
if ($Verifier) {
  $m = Get-Manquants -AvecDeno
  if ($m) { Write-Host "OUTILS MANQUANTS : $($m -join ', ')" } else { Write-Host 'OUTILS OK : yt-dlp, ffmpeg, ffprobe, deno' }
  Show-FfmpegEmule
  Show-Reglages
  return
}
$manquants = Get-Manquants
if ($manquants) { throw "Outils manquants : $($manquants -join ', '). Lance d'abord le script avec -InstallerOutils." }
if (-not (Get-Command deno -ErrorAction SilentlyContinue)) { Write-Host "DENO MANQUANT : yt-dlp en a besoin pour YouTube. Lance le script avec -InstallerOutils pour l'ajouter." }
if (-not $Source) { throw 'Donne un lien ou un fichier vidéo.' }

# --- Paramètres du téléchargement -------------------------------------------
if ($PSBoundParameters.ContainsKey('Pour') -and -not $Mode) { $Mode = 'WhatsApp' }   # « pour Discord » = version légère
if (-not $Dossier) { $Dossier = $cfg.Dossier }
if (-not $Mode) { $Mode = $cfg.Mode }
if ($LimiteMo -le 0) { $LimiteMo = @{ WhatsApp = [double]$cfg.LimiteMo; Discord = 9.5; Email = 13.5 }[$Pour] }
if (-not $Navigateur -and -not $SansNavigateur) { $Navigateur = $cfg.Navigateur }
$ouvrir = if ($SansOuvrir) { $false } elseif ($Ouvrir) { $true } else { [bool]$cfg.OuvrirExplorateur }

function ConvertTo-Secondes([string]$t) {
  if ($t -notmatch '^\d+(:\d{1,2}){0,2}([.,]\d+)?$') { throw "Temps invalide : « $t ». Exemples : 80, 1:20, 1:02:03." }
  $s = 0.0
  foreach ($p in $t.Replace(',', '.').Split(':')) { $s = $s * 60 + [double]::Parse($p, $invariant) }
  $s
}
function Format-Temps([double]$s) {
  $ts = [TimeSpan]::FromSeconds([math]::Floor($s))
  if ($ts.Hours -gt 0) { '{0}h{1:00}m{2:00}' -f $ts.Hours, $ts.Minutes, $ts.Seconds } else { '{0}m{1:00}' -f $ts.Minutes, $ts.Seconds }
}
$extrait = [bool]($Debut -or $Fin)
$coupeIn = @(); $coupeOut = @()
if ($extrait) {
  $sDebut = if ($Debut) { ConvertTo-Secondes $Debut } else { 0 }
  $sFin = if ($Fin) { ConvertTo-Secondes $Fin } else { $null }
  if ($null -ne $sFin -and $sFin -le $sDebut) { throw "La fin de l'extrait ($Fin) doit être après le début ($Debut)." }
  if ($sDebut -gt 0) { $coupeIn = @('-ss', $sDebut.ToString($invariant)) }
  if ($null -ne $sFin) { $coupeOut = @('-t', ($sFin - $sDebut).ToString($invariant)) }
  $etiquette = 'extrait {0}-{1}' -f (Format-Temps $sDebut), $(if ($null -ne $sFin) { Format-Temps $sFin } else { 'fin' })
}

$ffmpeg = (Get-Command ffmpeg).Source
$ffprobe = (Get-Command ffprobe).Source
$travail = Join-Path ([IO.Path]::GetTempPath()) ('video-downloader-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Force -Path $travail, $Dossier | Out-Null
# Raison courte d'un échec de yt-dlp, lisible en une ligne (le détail complet : -Detail).
function Get-RaisonEchec([string[]]$messages) {
  $err = ($messages | Where-Object { $_ -match 'ERROR' }) -join ' '
  if ($err -match 'login|log in|sign in|cookies|members|private|authenticat|registered users|not available to you') {
    return "post réservé aux membres, connexion navigateur nécessaire (relancer avec -Navigateur chrome, edge, firefox, safari ou brave)"
  }
  if ($err -match 'Unsupported URL') { return 'site non pris en charge ou lien qui ne mène pas à une vidéo' }
  if ($err -match 'unavailable|has been removed|does not exist|404') { return 'vidéo introuvable ou supprimée' }
  if ($err -match 'HTTP Error 403|Unable to extract|Requested format is not available') { return 'le site a bloqué yt-dlp (le mettre à jour puis réessayer une fois)' }
  if ($err -match 'getaddrinfo|Failed to resolve|timed out|Connection') { return 'pas de connexion au site (vérifier internet)' }
  if ($err) { $e = ($err -replace '\s+', ' ' -replace '^.*?ERROR:\s*', '').Trim(); if ($e.Length -gt 160) { $e = $e.Substring(0, 160) + '…' }; return "aucune vidéo récupérée ($e)" }
  'aucune vidéo récupérée (relancer avec -Detail pour voir pourquoi)'
}
# Nom court de la version d'un fichier (WhatsApp, Max, MP3…), pour la ligne OK.
function Get-Etiquette([string]$nom) {
  $sansExt = [IO.Path]::GetFileNameWithoutExtension($nom)
  switch ([IO.Path]::GetExtension($nom).ToLower()) {
    '.mp3' { 'MP3'; return }
    '.txt' { 'Texte'; return }
  }
  if ($sansExt -match ' - (Max|WhatsApp|Discord|Email)$') { $Matches[1] } else { 'Vidéo' }
}
# Fin du script : une seule ligne « OK : <versions> », que Claude recopie telle quelle (pas de lien : l'application
# Claude refuse d'ouvrir un file:/// hors des dossiers de la session, et l'Explorateur montre déjà le fichier).
# Si l'Explorateur ne s'ouvre pas, le dossier est ajouté en texte simple.
$fichiersCrees = New-Object System.Collections.Generic.List[string]
function Add-Fichier([string]$chemin) { $fichiersCrees.Add((Resolve-Path -LiteralPath $chemin).ProviderPath) }
function Show-Fichiers {
  if (-not $fichiersCrees.Count) { return }
  foreach ($f in $fichiersCrees) { Write-Detail "FICHIER LOCAL : $f" }
  $versions = ($fichiersCrees | ForEach-Object { Get-Etiquette ([IO.Path]::GetFileName($_)) }) -join ' + '
  if ($extrait) { $versions = "extrait $versions" }
  $montre = $ouvrir -and (Show-DansExplorateur $fichiersCrees[0])
  if ($montre) { Write-Host "OK : $versions" }
  else { Write-Host "OK : $versions, dans $([IO.Path]::GetDirectoryName($fichiersCrees[0]))" }
}
# Montre le fichier sélectionné dans l'Explorateur (Finder sur Mac), sans attendre : jamais bloquant.
# Windows : si une fenêtre est déjà ouverte sur ce dossier, on y sélectionne le fichier au lieu d'en ouvrir une autre
# (plusieurs liens à la suite = une seule fenêtre).
# Renvoie $true si une fenêtre montre le fichier, $false sinon (Linux, erreur).
function Show-DansExplorateur([string]$f) {
  try {
    if ($surWindows) {
      $dossierFichier = [IO.Path]::GetDirectoryName($f).TrimEnd('\')
      $nom = [IO.Path]::GetFileName($f)
      $shell = New-Object -ComObject Shell.Application
      # Cherche une fenêtre déjà ouverte sur le dossier, y sélectionne le fichier (ParseName refait à chaque fois,
      # pour viser la bonne entrée même après un rafraîchissement) et renvoie : $true si le fichier est bien
      # sélectionné après coup, $false si la fenêtre existe mais pas la sélection, $null si aucune fenêtre.
      $viser = {
        foreach ($w in @($shell.Windows())) {
          try { $p = $w.Document.Folder.Self.Path } catch { continue }
          if ($p -and $p.TrimEnd('\') -eq $dossierFichier) {
            $item = $w.Document.Folder.ParseName($nom)
            if ($item) { $w.Document.SelectItem($item, 1 + 4 + 8 + 16) }
            $sel = @($w.Document.SelectedItems() | ForEach-Object { $_.Name })
            return ($sel -contains $nom)
          }
        }
        $null
      }
      if ($null -eq (& $viser)) { Start-Process explorer.exe -ArgumentList "/select,`"$f`"" }
      # La vue se rafraîchit parfois après coup (dossier Google Drive surtout, ou fichier remplacé) et perd la
      # sélection : on la refait jusqu'à ce qu'elle tienne (3 contrôles d'affilée), au plus ~6 s, sans jamais
      # attendre la fermeture de la fenêtre.
      $stable = 0
      for ($i = 0; $i -lt 20 -and $stable -lt 3; $i++) {
        Start-Sleep -Milliseconds 300
        if ((& $viser) -eq $true) { $stable++ } else { $stable = 0 }
      }
      Write-Detail "EXPLORATEUR : fichier sélectionné (stable=$stable)"
      return $true
    }
    if ($surMac) { Start-Process open -ArgumentList @('-R', $f); return $true }
  } catch { Write-Detail "EXPLORATEUR : ouverture impossible ($($_.Exception.Message))" }
  $false
}

try {
  # --- 1. Source ------------------------------------------------------------
  $telecharge = $false
  if ($Source -match '^https?://') {
    Update-YtDlp
    $url = $Source
    # Liens courts LinkedIn et paramètres de partage : on résout et on nettoie
    if ($url -match '^https?://lnkd\.in/') {
      try {
        $h = New-Object System.Net.Http.HttpClient
        $r = $h.GetAsync($url).GetAwaiter().GetResult()
        $url = $r.RequestMessage.RequestUri.AbsoluteUri
        $h.Dispose()
      } catch { }
    }
    if ($url -match 'linkedin\.com/') { $url = ($url -split '\?')[0] }
    $format = if ($Mode -eq 'Audio') { 'ba/b' } else { 'bv*[vcodec^=avc1]+ba[ext=m4a]/bv*+ba/b' }
    $ytArgs = @('--ignore-config', '--no-progress', '--no-playlist',
      '-o', '%(uploader,channel,creator|Video)s - %(title).80B [%(id).40B].%(ext)s',
      '--windows-filenames', '-P', $travail)
    if ($Texte) {
      # Sous-titres seulement : langue d'origine (pistes « -orig » de YouTube), sinon français, sinon anglais
      $ytArgs += @('--skip-download', '--write-subs', '--write-auto-subs', '--sub-format', 'vtt/srt/best',
        '--sub-langs', 'fr,fr-FR,fr-orig,en,en-US,en-GB,.*-orig')
    } else { $ytArgs += @('-f', $format, '--merge-output-format', 'mp4') }
    if ($Navigateur) { $ytArgs += @('--cookies-from-browser', $Navigateur) }
    $ytArgs += $url
    if ($Detail) { & yt-dlp @ytArgs | Out-Host; $sortieYt = @() }
    else {
      # Silencieux : on garde les messages pour en tirer une raison courte en cas d'échec.
      $ancien = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
      $sortieYt = @(& yt-dlp --quiet --no-warnings @ytArgs 2>&1 | ForEach-Object { "$_" })
      $ErrorActionPreference = $ancien
    }

    # --- Texte des sous-titres ----------------------------------------------
    if ($Texte) {
      $subs = @(Get-ChildItem -LiteralPath $travail -File | Where-Object { $_.Extension -in '.vtt', '.srt' })
      if (-not $subs) { throw "pas de sous-titres : cette vidéo n'a ni sous-titres ni sous-titres automatiques ; impossible d'en tirer le texte." }
      $choix = $null
      foreach ($motif in '\.fr-orig\.', '-orig\.', '\.fr(-FR)?\.', '\.en(-\w+)?\.') {
        $choix = $subs | Where-Object { $_.Name -match $motif } | Select-Object -First 1
        if ($choix) { break }
      }
      if (-not $choix) { $choix = $subs[0] }
      $sansExt = [IO.Path]::GetFileNameWithoutExtension($choix.Name)   # « titre [id].fr-orig »
      $langue = [IO.Path]::GetExtension($sansExt).TrimStart('.')
      $baseTexte = [IO.Path]::GetFileNameWithoutExtension($sansExt)
      $lignes = New-Object System.Collections.Generic.List[string]
      foreach ($l in (Get-Content -LiteralPath $choix.FullName -Encoding UTF8)) {
        $l = $l.Trim()
        if (-not $l -or $l -eq 'WEBVTT' -or $l -match '-->' -or $l -match '^\d+$' -or $l -match '^(Kind|Language|NOTE|STYLE)\b') { continue }
        $l = (($l -replace '<[^>]+>', '') -replace '&nbsp;', ' ' -replace '&amp;', '&' -replace '&lt;', '<' -replace '&gt;', '>' -replace '&#39;', "'" -replace '&quot;', '"').Trim()
        # Les sous-titres automatiques répètent la ligne précédente à chaque bloc : on ne la garde qu'une fois
        if ($l -and ($lignes.Count -eq 0 -or $lignes[$lignes.Count - 1] -ne $l)) { $lignes.Add($l) }
      }
      # Lignes d'environ 100 caractères, plus faciles à lire qu'un seul bloc
      $mots = ($lignes -join ' ') -split '\s+' | Where-Object { $_ }
      $sortieTexte = New-Object System.Text.StringBuilder
      [void]$sortieTexte.AppendLine("Source : $Source").AppendLine("Langue des sous-titres : $langue").AppendLine()
      $ligne = ''
      foreach ($mot in $mots) {
        if ($ligne.Length + $mot.Length + 1 -gt 100) { [void]$sortieTexte.AppendLine($ligne); $ligne = $mot } else { $ligne = if ($ligne) { "$ligne $mot" } else { $mot } }
      }
      if ($ligne) { [void]$sortieTexte.AppendLine($ligne) }
      $fichierTexte = Join-Path $Dossier "$baseTexte.txt"
      [IO.File]::WriteAllText($fichierTexte, $sortieTexte.ToString(), (New-Object Text.UTF8Encoding $true))
      Write-Detail ("TEXTE    : {0}  ({1} mots, langue {2})" -f $fichierTexte, @($mots).Count, $langue)
      Add-Fichier $fichierTexte
      Show-Fichiers
      return
    }

    $src = Get-ChildItem -LiteralPath $travail -File |
      Where-Object { $_.Extension -notin '.part', '.ytdl', '.json', '.jpg', '.webp', '.png', '.vtt', '.srt' } |
      Sort-Object Length -Descending | Select-Object -First 1 -ExpandProperty FullName
    if (-not $src) { throw (Get-RaisonEchec $sortieYt) }
    $telecharge = $true
  } else {
    if ($Texte) { throw 'Le texte ne peut être récupéré que depuis un lien.' }
    $src = (Resolve-Path -LiteralPath $Source).Path
  }
  $base = [IO.Path]::GetFileNameWithoutExtension($src)
  $ext = [IO.Path]::GetExtension($src)
  if (-not $telecharge) { $base = $base -replace ' - Max$', '' }   # fichier local déjà préparé en Max

  # --- 2. Extrait -----------------------------------------------------------
  if ($extrait) {
    $base = "$base - $etiquette"
    if ($Mode -ne 'Audio') {
      # Découpe précise à l'image près : réencodage en qualité quasi transparente (CRF 18)
      $coupe = Join-Path $travail 'extrait.mp4'
      & $ffmpeg -y -hide_banner -loglevel error @coupeIn -i $src @coupeOut -c:v libx264 -preset medium -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart $coupe
      if (-not (Test-Path -LiteralPath $coupe)) { throw "découpe impossible : vérifie que le début et la fin sont dans la durée de la vidéo." }
      $src = $coupe; $ext = '.mp4'; $coupeIn = @(); $coupeOut = @()
    }
  }

  function Get-Info($f) {
    $j = & $ffprobe -v error -show_entries 'format=duration,size:stream=codec_type,codec_name,width,height,bit_rate' -of json $f | Out-String | ConvertFrom-Json
    $v = $j.streams | Where-Object { $_.codec_type -eq 'video' } | Select-Object -First 1
    $a = $j.streams | Where-Object { $_.codec_type -eq 'audio' } | Select-Object -First 1
    [pscustomobject]@{
      Dur = [double]$j.format.duration; Size = [double]$j.format.size
      W = [int]$v.width; H = [int]$v.height; V = $v.codec_name
      A = $(if ($a) { $a.codec_name } else { $null }); ABps = $(if ($a -and $a.bit_rate) { [double]$a.bit_rate } else { 0 })
    }
  }
  function Get-Filtre($h) { "scale='if(gt(iw,ih),-2,$h)':'if(gt(iw,ih),$h,-2)'" }

  # --- 3. Audio seul (MP3) --------------------------------------------------
  if ($Mode -eq 'Audio') {
    $sortie = Join-Path $Dossier "$base.mp3"
    $tmp = Join-Path $travail 'sortie.mp3'
    & $ffmpeg -y -hide_banner -loglevel error @coupeIn -i $src @coupeOut -vn -c:a libmp3lame -q:a 2 $tmp
    if (-not (Test-Path -LiteralPath $tmp)) { throw "son impossible à extraire : cette vidéo n'a peut-être pas de piste audio." }
    Move-Item -LiteralPath $tmp -Destination $sortie -Force
    Write-Detail ("AUDIO    : {0}  ({1:N1} Mo)  MP3" -f $sortie, ((Get-Item -LiteralPath $sortie).Length / 1MB))
    Add-Fichier $sortie
    Show-Fichiers
    return
  }

  # --- 4. Version Max -------------------------------------------------------
  if ($Mode -in 'Max', 'LesDeux') {
    if ($telecharge -or $extrait) {
      $dest = Join-Path $Dossier "$base - Max$ext"
      if ($Mode -eq 'LesDeux') { Copy-Item -LiteralPath $src -Destination $dest -Force }
      else { Move-Item -LiteralPath $src -Destination $dest -Force; $src = $dest }
      Write-Detail ("MAX      : {0}  ({1:N1} Mo){2}" -f $dest, ((Get-Item -LiteralPath $dest).Length / 1MB), $(if ($extrait) { '  extrait réencodé en CRF 18 (qualité quasi identique)' } else { '' }))
      Add-Fichier $dest
    } else { Write-Detail 'MAX      : fichier local conservé tel quel.'; Add-Fichier $src }
  }

  # --- 5. Version légère (WhatsApp, Discord, e-mail) -------------------------
  if ($Mode -in 'WhatsApp', 'LesDeux') {
    $info = Get-Info $src
    $budget = $LimiteMo * 1MB * 0.985          # marge : l'encodage 2 passes dépasse d'environ 1,3 %
    $sortie = Join-Path $Dossier "$base - $Pour.mp4"
    $tmp = Join-Path $travail 'sortie.mp4'
    $serre = ($budget * 8 / $info.Dur) -lt 600000  # moins de 600 kb/s au total : on économise sur le son

    if ($info.V -eq 'h264' -and ($info.A -eq 'aac' -or -not $info.A) -and $info.Size -le $budget) {
      & $ffmpeg -y -hide_banner -loglevel error -i $src -c copy -movflags +faststart $tmp
      $comment = 'copiée sans réencodage (déjà compatible, aucune perte)'
    } else {
      if ($info.A -eq 'aac' -and $info.ABps -gt 0 -and $info.ABps -le 132000 -and -not $serre) { $aArgs = @('-c:a', 'copy'); $abps = $info.ABps }
      elseif ($info.A) { $ab = if ($serre) { 64 } elseif ($info.Dur -gt 1200) { 96 } else { 128 }; $aArgs = @('-c:a', 'aac', '-b:a', "${ab}k", '-ac', '2', '-ar', '44100'); $abps = $ab * 1000 }
      else { $aArgs = @('-an'); $abps = 0 }

      $vb = ($budget * 8 / $info.Dur) - $abps   # débit vidéo disponible (bit/s)
      $petit = [math]::Min($info.W, $info.H)
      $echelle = @(1080, 720, 540, 480, 360) | Where-Object { $_ -le $petit }
      if (-not $echelle) { $echelle = @($petit) }

      function Get-DebitEchantillon($h, $crf) {
        $entier = $info.Dur -le 45
        $duree = if ($entier) { $info.Dur } else { 15 }
        $debuts = if ($entier) { @(0) } else { @(0.15, 0.5, 0.85) | ForEach-Object { [math]::Floor($_ * ($info.Dur - $duree)) } }
        $octets = 0; $secs = 0
        foreach ($s in $debuts) {
          $p = Join-Path $travail 'sonde.mp4'
          & $ffmpeg -y -hide_banner -loglevel error -ss $s -t $duree -i $src -an -vf (Get-Filtre $h) -c:v libx264 -preset veryfast -crf $crf -pix_fmt yuv420p $p
          $octets += (Get-Item -LiteralPath $p).Length; $secs += $duree
        }
        $octets * 8 / $secs
      }

      $h = $null
      foreach ($cand in $echelle) { if ((Get-DebitEchantillon $cand $CrfPlancher) -le $vb) { $h = $cand; break } }
      if ($h) { $cible = [math]::Min($vb, (Get-DebitEchantillon $h $CrfPlafond)); $pourquoi = "le CRF $CrfPlancher tient dans la limite" }
      else { $h = $echelle[-1]; $cible = $vb; $pourquoi = 'limite très serrée : plus basse résolution, tout le budget' }
      $cible = [math]::Max($cible, 150000)

      for ($essai = 1; $essai -le 2; $essai++) {
        $kb = [int]($cible / 1000)
        $v = @('-vf', (Get-Filtre $h), '-c:v', 'libx264', '-preset', 'slow', '-b:v', "${kb}k", '-maxrate', "$([int]($kb * 1.6))k",
          '-bufsize', "$($kb * 3)k", '-profile:v', 'high', '-pix_fmt', 'yuv420p', '-passlogfile', (Join-Path $travail 'passe'))
        & $ffmpeg -y -hide_banner -loglevel error -i $src @v -pass 1 -an -f mp4 $nulDev
        & $ffmpeg -y -hide_banner -loglevel error -i $src @v -pass 2 @aArgs -movflags +faststart $tmp
        if ((Get-Item -LiteralPath $tmp).Length -le $LimiteMo * 1MB) { break }
        $cible = $cible * 0.93                  # filet de sécurité : dépassement -> 7 % de moins
      }
      $comment = "réencodée en ${h}p, vidéo $([int]($cible / 1000)) kb/s ($pourquoi)"
    }
    if ((Get-Item -LiteralPath $tmp).Length -gt $LimiteMo * 1MB) { Write-Host "ATTENTION : la version $Pour dépasse encore la limite de $LimiteMo Mo ; proposer un extrait plus court." }
    Move-Item -LiteralPath $tmp -Destination $sortie -Force
    Write-Detail ("{0,-8} : {1}  ({2:N2} Mo)  {3}" -f $Pour.ToUpper(), $sortie, ((Get-Item -LiteralPath $sortie).Length / 1MB), $comment)
    Add-Fichier $sortie
  }
  Show-Fichiers
} finally {
  Remove-Item -LiteralPath $travail -Recurse -Force -ErrorAction SilentlyContinue
}
