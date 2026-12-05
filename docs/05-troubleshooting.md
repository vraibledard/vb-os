# 05 — Dépannage

Chaque entrée : **symptôme → cause probable → solution**.

## 1. `./auto/config: /bin/sh^M: bad interpreter`
**Cause** : fins de ligne Windows (CRLF) dans un script.
**Solution** :
```bash
./scripts/check-layout.sh --fix
```
ou `sed -i 's/\r$//' iso/auto/config` (idem pour tout script touché).
Faire aussi `git config core.autocrlf false` pour éviter que ça revienne.

## 2. `lb: command not found`
**Cause** : live-build absent (ou on est sous Windows).
**Solution** : `sudo apt update && sudo apt install live-build` **dans Debian**
(WSL2 `wsl -d Debian` ou VM). Sur Windows natif, aucun build n'est possible.

## 2 bis. `E: You have specified an invalid value for LB_COMPRESSION`
**Cause** : `--compression zstd` n'existe pas dans live-build 1:20250505.
**Solution** : `VBS_COMPRESSION="xz"` (par défaut dans `auto/config`), ou `lz4`.
Vérifier les valeurs admises avec `lb config --help | grep -A2 compression`.

## 2 ter. `W: A value of 'false' for option LB_DEBIAN_INSTALLER is deprecated`
**Cause** : ancienne valeur d'option.
**Solution** : `--debian-installer none` (déjà corrigé).

## 3. Le build s'arrête pendant l'installation des paquets
**Cause** : nom de paquet inexistant dans trixie (renommé) ou dépôt manquant.
**Solution** :
```bash
./scripts/verify-packages.sh --update
```
puis corriger les lignes `[ABSENT]` / décommenter les « À CONFIRMER ».
Vérifier `--archive-areas` (main contrib non-free-firmware).

## 4. Le build meurt (OOM) ou la machine se fige
**Cause** : `mksquashfs` en `xz` consomme ~2 Go ; sur 4 Go c'est limite.
**Solution** : passer temporairement `VBS_COMPRESSION="lz4"` dans `auto/config`
(ISO plus grosse, build bien plus léger), fermer le reste, ajouter de la
swap/zram, ou construire via GitHub Actions.

## 5. « No space left on device »
**Cause** : disque plein (chroot + binary + ISO ≈ 12–15 Go).
**Solution** :
```bash
df -h ~
cd iso && ./auto/clean      # supprime les sorties, garde les sources
```
Libérer de l'espace, puis relancer. Les sources ne sont jamais supprimées.

## 6. Plymouth : messages texte au lieu du thème
**Cause** : script Plymouth en erreur, thème non installé, ou `quiet splash`
retiré de la ligne de commande.
**Solution** : relancer `plymouth-set-default-theme vbsos && update-initramfs -u`,
vérifier `/etc/plymouth/plymouthd.conf` (`Theme=vbsos`), et tester le script
en VM (`plymouthd --no-daemon --debug` + `plymouth --show-splash`).
Pour voir les erreurs : démarrer sans `quiet splash` (ligne GRUB modifiable
avec `e`) → messages noyau lisibles.

## 7. SDDM : fond noir, ou aucun utilisateur « live »
**Cause** : image de fond absente (assets non générés) ou identifiant de session
incorrect (`plasma.desktop` vs `plasmawayland.desktop` selon la version).
**Solution** : générer les assets (`tools/make-assets.ps1`) ; si l'auto-connexion
échoue, SDDM affiche le formulaire — se connecter avec `live` / `live`.
Changer `Session=` dans `etc/sddm.conf.d/vbsos.conf` si la session diffère.

## 8. Plasma ne démarre pas (écran noir) / écran de connexion en boucle
**Cause** : session Wayland incompatible avec le GPU, ou réglage KDE invalide.
**Solution** : à l'écran de connexion, choisir **Plasma (X11)**. En console
(`Ctrl+Alt+F3`) :
```bash
mv ~/.config/kwinrc ~/.config/kwinrc.bak      # ou l'original dans /etc/xdg/kwinrc
```
Puis relancer la session. Un `/etc/xdg/kwinrc` invalide est très rarement fatal :
KWin ignore les clés inconnues.

## 9. Pas de Wi-Fi
**Cause** : firmware absent de l'ISO (carte récente).
**Solution** : Ethernet, puis
```bash
sudo apt update && sudo apt install firmware-<modele>
```
Vérifier avec `lspci -nnk | grep -A3 -i net`. Pour la v0.2 : ajouter le firmware
manquant à `30-firmware.list.chroot` (voir `06-roadmap.md`).

## 10. L'installateur Calamares garde le branding Debian
**Cause** : `settings.conf` avec une autre forme que `branding: debian`, ou branding
`vbsos` absent.
**Solution** : ouvrir `/etc/calamares/settings.conf` dans l'ISO live et chercher
la ligne branding ; comparer avec `/etc/calamares/settings.conf.orig`.
Vérifier que `/etc/calamares/branding/vbsos/branding.desc` + `logo.png` existent.
Le hook `0400` signale déjà ces cas dans le journal du build.

## 11. L'installation Calamares échoue sur la partition
**Cause** : disque non sélectionné, EFI manquant, disque occupé.
**Solution** : vérifier UEFI vs BIOS, créer une partition EFI de 512 Mo si
nécessaire, fermer les systèmes de fichiers montés. Tester d'abord en VM.

## 12. L'ISO ne démarre pas en UEFI
**Cause** : amorçage EFI non embarqué (ou ISO gravée en mode incompatible).
**Solution** : vérifier `--bootloaders "grub-efi syslinux"` dans `auto/config`,
écrire l'ISO en mode « DD/image » (pas « ISO » brut), tester avec Ventoy.
Vérifier la présence de `/EFI/BOOT/BOOTX64.EFI` dans l'ISO montée.

## 13. `git` veut committer des fichiers de plusieurs Go
**Cause** : `.gitignore` contourné ou fichiers ajoutés de force.
**Solution** :
```bash
git rm -r --cached iso/binary iso/chroot iso/.build 2>/dev/null || true
```
Ne jamais `git add -f` ces dossiers. Le `.gitignore` les exclut déjà.

## 14. Le paquet KDE du fond d'écran ne s'affiche pas
**Cause** : `metadata.json` mal formé ou `contents/images/` manquant.
**Solution** : vérifier `metadata.json` (`KPackageStructure: Plasma/Wallpaper`),
puis dans Plasma : clic droit sur le bureau → Configurer → Ajouter un fond →
**Obtenir de nouveaux plugins** → sélectionner « VB'S OS Beta ».
En terminal : `plasma-apply-wallpaperimage /usr/share/wallpapers/VBSOS/contents/images/2560x1440.png`.

## 15. Outil utile
```bash
./scripts/check-layout.sh        # CRLF, BOM, JSON, syntaxe, fichiers, doublons
./scripts/verify-packages.sh     # paquets Debian (sur Debian)
```
Ce sont des contrôles **statiques** : ils ne remplacent pas un test en VM.
