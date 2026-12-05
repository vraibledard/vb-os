#!/usr/bin/env bash
# =============================================================================
#  VB'S OS Beta — construction de l'ISO (conteneur CI ou Debian 13 / WSL2)
# -----------------------------------------------------------------------------
#  Usage :
#      # dans un conteneur Debian 13 (ce que fait GitHub Actions)
#      docker run --rm --privileged -v "$PWD:/build" -w /build \
#        debian:trixie bash /build/scripts/ci-build-iso.sh
#
#      # sur un Debian 13 (WSL2), en root :
#      sudo ./scripts/ci-build-iso.sh
#
#  Ce script existe pour une raison précise : le build était écrit en ligne
#  dans le workflow, entre guillemets simples (`bash -lc '...'`). La moindre
#  apostrophe interne (expression `sed`) fermait la chaîne et cassait la
#  commande. Un fichier versionné supprime ce problème et sert aussi en local.
# =============================================================================

set -euo pipefail

cd "$(dirname "$0")/.."
echo "== VB'S OS Beta — build depuis $(pwd)"

# --- Outils de build --------------------------------------------------------
# live-build ne les « Recommends » que si les recommandations sont activées :
# on les installe explicitement (xorriso, syslinux/isolinux, grub, mtools).
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
	live-build debootstrap ca-certificates \
	squashfs-tools xorriso isolinux syslinux syslinux-common \
	grub-pc-bin grub-efi-amd64-bin mtools dosfstools \
	zstd xz-utils bzip2 file

# --- Dépôts : ajouter contrib + non-free-firmware --------------------------
# L'image debian:trixie ne configure que « main » : sans ces composants, les
# firmwares Wi-Fi/GPU paraissent absents et la vérification est trompeuse.
if [ -f /etc/apt/sources.list.d/debian.sources ]; then
	sed -i -E "s/^Components: .*/Components: main contrib non-free-firmware/" \
		/etc/apt/sources.list.d/debian.sources
	apt-get update
fi

# --- Vérification des paquets (informative, ne bloque pas) -----------------
./scripts/verify-packages.sh || true

# --- Configuration puis build ----------------------------------------------
df -h . || true
cd iso
./auto/config
./auto/build

echo "== Terminé. ISO attendue dans iso/ :"
ls -la ./*.iso 2>/dev/null || echo "  ATTENTION : aucune ISO produite."
