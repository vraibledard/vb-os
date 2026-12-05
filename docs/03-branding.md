# 03 — Identité visuelle VB'S OS Beta

Style : **gaming futuriste**, sombre, lisible. Palette : **noir, violet, bleu
électrique**. Animations **légères** (pensées pour un GPU intégré et 4 Go de RAM).

## 1. Palette officielle

| Rôle | Nom | Hex | RGB | Usage |
|---|---|---|---|---|
| Fond profond | `#050308` | Noir | 5, 3, 8 | fenêtres, terminal |
| Fond panneau | `#130B20` | Noir-violet | 19, 11, 32 | panneaux, barres |
| Fond accent | `#1B0B2E` | Violet profond | 27, 11, 46 | sélection au repos, en-têtes |
| Accent | `#6D28D9` | Violet | 109, 40, 217 | boutons, sélection |
| Accent survol | `#A855F7` | Violet clair | 168, 85, 247 | survol, liens visités |
| Focus / néon | `#00D4FF` | Bleu électrique | 0, 212, 255 | focus, bordure active |
| Lien | `#2563EB` | Bleu | 37, 99, 235 | liens |
| Texte | `#E8E6F0` | Blanc cassé | 232, 230, 240 | texte principal |
| Texte inactif | `#8A86A0` | Gris-violet | 138, 134, 160 | texte secondaire |

Codes de statut (accessibilité, daltonisme) :
`#EB5757` (erreur), `#E6B450` (avertissement), `#3CDC96` (succès).

## 2. Typographie

| Usage | Police | Réglage |
|---|---|---|
| Interface | **Inter** | 10 pt |
| Terminal / code | **JetBrains Mono** | 10 pt |
| Titres | Inter Semibold | +1 pt |
| Émojis | **Noto Color Emoji** | — |

Les paquets `fonts-inter` et `fonts-jetbrains-mono` sont dans
`10-desktop-kde.list.chroot`.

## 3. Couches du thème (du plus sûr au plus risqué)

| Couche | Fichier | Risque si erreur | État |
|---|---|---|---|
| Couleurs KDE | `usr/share/color-schemes/VBSOSBeta.colors` | faible (fallback Breeze) | ✅ |
| Préférences KDE | `etc/xdg/kdeglobals` | faible (clés ignorées) | ✅ |
| Effets KWin | `etc/xdg/kwinrc` | faible (effets par défaut) | ✅ |
| Fond d'écran | paquet `Plasma/Wallpaper` `VBSOS` | faible (fond uni) | ✅ |
| Écran de connexion | `etc/sddm.conf.d/vbsos.conf` | moyen (formulaire SDDM) | ✅ |
| Démarrage | thème Plymouth `vbsos` (script) | faible (retour texte) | ✅ |
| Installateur | `etc/calamares/branding/vbsos/` | moyen (logo par défaut) | ✅ |
| Splash Plasma | `ksplashrc` | — | garde Breeze (v0.2) |

Pourquoi pas de **look-and-feel** complet en v0.1 : un paquet `Plasma/LookAndFeel`
mal formé peut laisser un écran noir à la connexion. Il sera écrit et **testé en VM**
en v0.2 (voir `06-roadmap.md`).

## 4. Notes

### 4.1 Couleurs
`VBSOSBeta.colors` suit le format officiel KDE (`#RRGGBB` = `R,G,B` décimal).
Aucune clé n'est obligatoire : KDE complète les manquantes avec Breeze.

### 4.2 Fond d'écran
Le paquet `/usr/share/wallpapers/VBSOS/` contient :
```
metadata.json                                    (KPackage Plasma/Wallpaper)
contents/images/2560x1440.png
```
`metadata.json` est au format officiel Plasma 6. Le PNG est produit par
`tools/make-assets.ps1` à partir de l'image source
`branding/wallpapers/_source/vbsos-wallpaper-source.jpg`.

### 4.3 Premier démarrage
`/usr/local/bin/vbsos-firstrun` (lancé une fois par utilisateur via
`etc/xdg/autostart/vbsos-firstrun.desktop`) appelle :
```bash
plasma-apply-colorscheme VBSOSBeta
plasma-apply-wallpaperimage /usr/share/wallpapers/VBSOS/contents/images/2560x1440.png
```
puis pose un marqueur `~/.config/vbsos/firstrun.done`. Si l'un des outils est
absent, il ne fait rien (aucune erreur visible pour l'utilisateur).

### 4.4 Écran de connexion (SDDM)
Thème **Breeze** (installé) + `Background` pointant sur le fond VB'S OS.
Config : `etc/sddm.conf.d/vbsos.conf`. Si le fichier de fond manque, SDDM
affiche un fond uni.

Session automatique : `Session=plasma.desktop` (Wayland sous Plasma 6).
Si l'identifiant diffère sur ton image, l'auto-connexion échoue et SDDM affiche
le formulaire : utilisateur `live`, mot de passe `live` (pas un blocage).

### 4.5 Démarrage (Plymouth)
`vbsos.script` est un thème de type **script** : pas d'image requise, pas
d'animation par frame. Il affiche :
- fond dégradé noir → violet profond,
- « VB'S OS » en violet, « BETA » en bleu électrique,
- « Chargement » + pourcentage (chiffres cyan), « Prêt » à 100 %,
- messages système et invite de mot de passe (chiffrement).

En cas d'erreur du script, Plymouth retombe sur l'affichage texte : **pas
d'écran noir**. À vérifier en VM.

### 4.6 Installateur (Calamares)
`etc/calamares/branding/vbsos/branding.desc` remplace le branding Debian
(le hook `0400` modifie `branding: debian` → `branding: vbsos` dans
`/etc/calamares/settings.conf`, avec sauvegarde `.orig`).

Le logo `logo.png` est généré par `tools/make-assets.ps1`.

### 4.7 Bootloader de l'ISO
Le menu GRUB/syslinux n'est **pas** personnalisé en v0.1 (risque de casser
l'amorçage). L'identité de l'ISO (nom, Application, volume) est fixée dans
`auto/config`. Un thème GRUB est prévu en v0.2.

## 5. Animations (sobriété)

| Réglage | Valeur | Effet |
|---|---|---|
| `[KDE] AnimationDurationFactor` | `0.85` | transitions ~15 % plus rapides |
| `[Plugins] blurEnabled` | `false` | désactive l'effet le plus coûteux (GPU intégré) |
| `[Compositing] MaxFPS` | `60` | plafonne le compositeur |
| `[Compositing] LatencyPolicy` | `LowLatency` | frappe/curseur plus réactifs |
| Plymouth | statique | aucune animation par frame au démarrage |

Règles pour la suite : uniquement des transitions d'opacité/position ≤ 200 ms,
jamais de flou animé, jamais de shaders, respecter « Réduire les animations »
de Plasma.

## 6. Accessibilité

- Contraste texte/fond ≈ 15:1 (largement au-dessus de 4,5:1).
- Focus cyan `#00D4FF` toujours visible sur les 3 fonds sombres.
- Ne jamais coder l'information par la couleur seule (statuts = couleur + icône/texte).
- Le thème fonctionne sans accents ni émojis si la police manque.
