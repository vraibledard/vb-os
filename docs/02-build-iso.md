# 02 — Construire l'ISO VB'S OS Beta

> Cette page ne suppose rien : chaque commande est expliquée avant d'être lancée.
> **Rien ici n'a encore été exécuté.** Aucune ISO n'existe à ce jour.

## 1. Ce dont le build a besoin

| Ressource | Minimum | Recommandé |
|---|---|---|
| Disque libre | 12 Go | 20 Go |
| RAM | 2 Go | 8 Go |
| CPU | 2 cœurs | 4 cœurs |
| Temps | 2 h | 40 min |
| Réseau | ~3 Go de téléchargement | idem |

Le build télécharge les paquets Debian (`deb.debian.org`), assemble un système
complet dans `iso/chroot/`, le compresse en squashfs, puis fabrique l'ISO hybride.
La compression `xz` (valeur standard des ISO Debian) est le poste le plus
gourmand : ~2 Go de RAM pour `mksquashfs`. Sur une machine à 4 Go, elle reste
utilisable mais lente.

**Sur ce PC (Windows 11, 4 Go de RAM, GPU intégré)** : le build local est possible
mais lent (2 à 4 h) et il faut ~15 Go de disque. La méthode A est fortement
recommandée.

---

## 2. Méthode A — GitHub Actions (recommandée, 0 €)

Pourquoi : le runner a 4 vCPU et 16 Go de RAM ; le build se fait dans un
conteneur Debian 13 ; l'ISO ressort en artefact téléchargeable.

1. Créer un dépôt GitHub **public** (gratuit) et y pousser ce dossier :
   ```bash
   git init
   git add .
   git commit -m "VB'S OS Beta — squelette initial"
   git branch -M main
   git remote add origin https://github.com/<ton-compte>/vbs-os.git
   git push -u origin main
   ```
   > `git push` publie ton code en ligne : c'est une action visible, à faire
   > seulement si tu le veux. Rien ne se publie automatiquement depuis ce dépôt.

2. Onglet **Actions** → **Build ISO** → **Run workflow**.

3. À la fin (~40 min), télécharger l'artefact **vbsos-beta-iso**.
   Il contient l'ISO découpée en morceaux (`*.part-*`) + `SHA256SUMS.txt`.

4. Reconstituer l'ISO sur ton PC (dans un dossier vide) :
   ```bash
   cat vbsos-beta-iso.part-* > vbsos-beta-amd64.iso
   sha256sum -c SHA256SUMS.txt      # Linux/macOS/Git Bash
   ```

Le workflow exécute aussi `scripts/check-layout.sh` avant le build : un échec
statique arrête la CI et affiche l'erreur.

> **Dépôt public obligatoire pour les artefacts.** Sur un dépôt **privé**, le
> stockage d'artefacts est limité à 500 Mo : l'envoi d'une ISO de ~3 Go
> échouera. Sur un dépôt **public**, Actions et les artefacts sont gratuits.
> Pour un dépôt privé, il faudra publier dans une *Release* (max 2 GiB par
> fichier) : c'est prévu en v0.2 (`06-roadmap.md`).

> Le build installé par ce workflow inclut explicitement les outils
> d'assemblage (`xorriso`, `isolinux`, `syslinux`, `grub-*-bin`, `mtools`,
> `dosfstools`) : `live-build` les « Recommends » et
> `--no-install-recommends` les retirerait.

---

## 3. Méthode B — WSL2 + Debian trixie (sur ce PC)

### 3.1 Installer WSL2 et Debian (une seule fois)
```bash
wsl --install -d Debian
```
Redémarrage possible. Ensuite, dans Debian :
```bash
sudo apt update
sudo apt install -y live-build debootstrap ca-certificates \
  squashfs-tools xorriso isolinux syslinux syslinux-common \
  grub-pc-bin grub-efi-amd64-bin mtools dosfstools \
  zstd xz-utils bzip2 file
```

### 3.2 Copier le projet HORS de `/mnt/c`
Très important : le chemin Windows contient un **espace** et une **apostrophe**
(`VB'S OS`), et `lb` casse sur ces caractères. On copie donc vers `~/vb-os` :
```bash
cp -r "/mnt/c/Users/jilan/Documents/VB'S OS" ~/vb-os
cd ~/vb-os
```

### 3.3 Configurer et construire
```bash
cd iso
./auto/config          # écrit les options de lb (une fois, ou après modif)
./auto/build           # lance le vrai build (« lb build noauto »)
```
`./auto/config` affiche la distribution, l'architecture et la compression.

`./auto/build` lance `lb build noauto` : le `noauto` est **indispensable**.
`lb build` n'assemble rien lui-même, il exécute `auto/build` puis s'arrête ;
sans `noauto`, `auto/build` rappellerait `lb build`, qui rappellerait
`auto/build`… et le build se terminerait sans aucune ISO. Le build :
1. télécharge la base Debian (debootstrap) ;
2. installe les 5 listes de paquets ;
3. exécute les hooks 0100 → 0500 dans le chroot ;
4. compresse le système (squashfs, xz) et écrit `iso/*.iso`.

Compter **2 à 4 h** sur cette machine. Surveiller l'espace disque :
```bash
df -h ~
```

### 3.4 Nettoyer et recommencer
```bash
cd ~/vb-os/iso
./auto/clean          # supprime chroot/, binary/, .build/ (« lb clean noauto »)
```

`auto/clean` ne passe pas `--purge` : `config/` contient les sources du projet
(listes de paquets, hooks, `includes.chroot/`), pas seulement des fichiers
générés.

### 3.5 Récupérer l'ISO vers Windows
```bash
cp /home/<utilisateur>/vb-os/iso/*.iso /mnt/c/Users/jilan/Downloads/
```

---

## 4. Méthode C — machine virtuelle Debian

Si WSL2 n'est pas disponible :

1. Installer **VirtualBox** (gratuit) ou **VMware Workstation Player** (gratuit).
2. Créer une VM Debian 13 (netinst) avec **4 vCPU, 8 Go de RAM, 30 Go de disque**.
3. Dans la VM :
   ```bash
   sudo apt update && sudo apt install -y live-build ca-certificates git
   git clone <ton-dépôt> ~/vb-os      # ou partager le dossier
   cd ~/vb-os/iso && ./auto/config && ./auto/build
   ```
4. Récupérer l'ISO via un dossier partagé ou `scp`.

---

## 5. Tester l'ISO sans risque

**Ne jamais écrire l'ISO sur le disque du PC hôte.**

- **VirtualBox** (gratuit) : nouvelle VM, 2 Go de RAM, disque 20 Go, attacher
  l'ISO en CD ; démarrer. Tester : Wi-Fi, son, écran, session Wayland/X11,
  l'installateur dans une VM **séparée** avec un disque virtuel dédié.
- **Ventoy** sur clé USB : copier l'ISO sur la clé, démarrer le PC dessus.
  L'installation sur disque efface le disque choisi : faire une sauvegarde d'abord,
  ou tester d'abord en VM.
- **QEMU** (Linux) :
  ```bash
  qemu-system-x86_64 -m 4096 -enable-kvm -cdrom vbsos-beta-amd64.iso -boot d
  ```

Checklist de premier test (à cocher pour la v0.1) :
- [ ] menu de démarrage, logo VB'S OS
- [ ] Plymouth (thème `vbsos` ou retour texte propre)
- [ ] SDDM : fond VB'S OS, utilisateur `live` connecté automatiquement
- [ ] Plasma 6 démarre (Wayland), couleurs VB'S OS appliquées
- [ ] Wi-Fi (firmware), son, résolution
- [ ] session X11 de secours
- [ ] Calamares : branding `vbsos`, installation sur disque virtuel
- [ ] redémarrage sur le système installé

---

## 6. Durcissement du build (optionnel, plus lent)

- `--apt-recommends false` : réduit la taille mais **casse** des dépendances KDE.
  À tester en dernier recours.
- `lz4` au lieu de `xz` : build nettement plus rapide et bien moins gourmand
  en RAM, ISO ~15 % plus grosse. Utile si la RAM manque.
  (`zstd` est **refusé** par live-build 1:20250505 : « invalid value for
  LB_COMPRESSION ». Le premier build du 2026-12-05 a buté dessus.)
- Retirer `firefox-esr`/`okular`/`mpv` des listes : ~400 Mo de moins.
