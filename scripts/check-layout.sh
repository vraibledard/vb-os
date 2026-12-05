#!/usr/bin/env bash
# =============================================================================
#  VB'S OS Beta — vérifications statiques
#  Usage :   ./scripts/check-layout.sh          (contrôle seulement)
#            ./scripts/check-layout.sh --fix    (corrige les fins de ligne CRLF)
# -----------------------------------------------------------------------------
#  Fonctionne sous Windows (Git Bash), Linux et macOS.
#  Ce script ne touche à rien sauf avec --fix (et alors uniquement les CRLF
#  des fichiers texte listés). Aucun paquet n'est installé, aucun réseau.
# =============================================================================

set -uo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 2

FIX=0
[ "${1:-}" = "--fix" ] && FIX=1

FAIL=0
WARN=0
ok()      { printf '  [OK]    %s\n' "$*"; }
warn()    { printf '  [WARN]  %s\n' "$*"; WARN=$((WARN + 1)); }
bad()     { printf '  [ECHEC] %s\n' "$*"; FAIL=$((FAIL + 1)); }
section() { printf '\n== %s ==\n' "$*"; }

# --- 1. Liste des fichiers texte du projet (hors artefacts de build) ---------
list_text_files() {
  find . \
    -path './.git' -prune -o \
    -path './iso/binary' -prune -o \
    -path './iso/binary.*' -prune -o \
    -path './iso/chroot' -prune -o \
    -path './iso/.build' -prune -o \
    -path './iso/cache' -prune -o \
    -path './out' -prune -o \
    -type f \
    \( -name '*.sh' -o -name '*.hook.chroot' -o -name '*.list.chroot' \
       -o -name '*.md' -o -name '*.yml' -o -name '*.yaml' -o -name '*.json' \
       -o -name '*.script' -o -name '*.plymouth' -o -name '*.colors' \
       -o -name '*.conf' -o -name '*.desktop' -o -name '*.desc' \
       -o -name 'kdeglobals' -o -name 'kwinrc' -o -name 'ksplashrc' \
       -o -name 'zramswap' -o -name 'config' -o -name 'build' -o -name 'clean' \
       -o -name '*.txt' -o -name '*.svg' -o -name 'vbsos-firstrun' \
       -o -name 'vbsos-info' -o -name 'vbsos-installer' \) \
    -print | sort
}

FILES=()
while IFS= read -r f; do
  FILES+=("$f")
done < <(list_text_files)

if [ "${#FILES[@]}" -eq 0 ]; then
  bad "aucun fichier texte trouvé : mauvais répertoire ?"
  exit 2
fi
printf '  %d fichiers texte analysés.\n' "${#FILES[@]}"

# --- 2. Fins de ligne CRLF (cassent les scripts Debian) ---------------------
section "Fins de ligne (LF obligatoire)"
crlf_count=0
for f in "${FILES[@]}"; do
  if grep -qU $'\r' -- "$f" 2>/dev/null; then
    crlf_count=$((crlf_count + 1))
    if [ "$FIX" -eq 1 ]; then
      sed -i 's/\r$//' -- "$f" && ok "CRLF corrigé : $f"
    else
      bad "CRLF dans $f  (lancer avec --fix)"
    fi
  fi
done
[ "$crlf_count" -eq 0 ] && ok "aucun CRLF détecté"

# --- 3. BOM UTF-8 ----------------------------------------------------------
section "BOM UTF-8"
bom_count=0
for f in "${FILES[@]}"; do
  head_bytes="$(head -c 3 -- "$f" 2>/dev/null | od -An -tx1 | tr -d ' \n')"
  if [ "$head_bytes" = "efbbbf" ]; then
    bom_count=$((bom_count + 1))
    warn "BOM UTF-8 dans $f (à retirer à la main : sed -i '1s/^\\xEF\\xBB\\xBF//' $f)"
  fi
done
[ "$bom_count" -eq 0 ] && ok "aucun BOM détecté"

# --- 4. JSON valide --------------------------------------------------------
section "JSON"
json_ok=0
json_skip=0
for f in "${FILES[@]}"; do
  case "$f" in
    *.json) ;;
    *) continue ;;
  esac
  # Node en premier : sous Windows, le « python3 » du Microsoft Store est un
  # raccourci factice qui échoue même sur un JSON valide.
  if command -v node >/dev/null 2>&1; then
    if node -e 'JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"))' "$f" 2>/dev/null; then
      json_ok=$((json_ok + 1))
    else
      bad "JSON invalide : $f"
    fi
  elif command -v python3 >/dev/null 2>&1 && python3 -c 'import sys; sys.exit(0)' >/dev/null 2>&1; then
    if python3 -c 'import json,sys; json.load(open(sys.argv[1], encoding="utf-8"))' "$f" 2>/dev/null; then
      json_ok=$((json_ok + 1))
    else
      bad "JSON invalide : $f"
    fi
  else
    json_skip=$((json_skip + 1))
  fi
done
if [ "$json_skip" -gt 0 ]; then
  warn "$json_skip fichier(s) JSON non validés (python3/node absent)"
elif [ "$json_ok" -gt 0 ]; then
  ok "$json_ok fichier(s) JSON valide(s)"
fi

# --- 5. Syntaxe bash des scripts ------------------------------------------
section "Syntaxe bash / sh"
for f in "${FILES[@]}"; do
  case "$f" in
    *.sh|*.hook.chroot) ;;
    *) continue ;;
  esac
  if bash -n -- "$f" 2>/dev/null; then
    :
  else
    bad "syntaxe bash : $f"
  fi
done
ok "contrôle de syntaxe terminé (détails ci-dessus si échec)"

# --- 6. Scripts : shebang et fin de fichier --------------------------------
section "Hooks et scripts"
for f in "${FILES[@]}"; do
  case "$f" in
    *.hook.chroot)
      if head -n1 -- "$f" | grep -q '^#!'; then
        :
      else
        bad "shebang absent : $f"
      fi
      if [ -n "$(tail -c 1 -- "$f" 2>/dev/null)" ]; then
        warn "pas de saut de ligne final : $f"
      fi
      ;;
    */auto/config|*/auto/build|*/auto/clean|*/config/includes.chroot/usr/local/bin/vbsos-*)
      if head -n1 -- "$f" | grep -q '^#!'; then
        ok "shebang présent : $f"
      else
        bad "shebang absent : $f"
      fi
      ;;
  esac
done

# --- 7. Fichiers indispensables -------------------------------------------
section "Fichiers indispensables"
REQUIRED=(
  "README.md"
  "iso/auto/config"
  "iso/auto/build"
  "iso/auto/clean"
  "iso/config/package-lists/00-base.list.chroot"
  "iso/config/package-lists/10-desktop-kde.list.chroot"
  "iso/config/package-lists/20-apps.list.chroot"
  "iso/config/package-lists/30-firmware.list.chroot"
  "iso/config/package-lists/90-vbsos.list.chroot"
  "iso/config/hooks/normal/0100-vbsos-identity.hook.chroot"
  "iso/config/hooks/normal/0200-vbsos-theme-check.hook.chroot"
  "iso/config/hooks/normal/0300-vbsos-services.hook.chroot"
  "iso/config/hooks/normal/0400-vbsos-calamares.hook.chroot"
  "iso/config/hooks/normal/0500-vbsos-cleanup.hook.chroot"
  "iso/config/includes.chroot/etc/xdg/kdeglobals"
  "iso/config/includes.chroot/etc/xdg/kwinrc"
  "iso/config/includes.chroot/etc/sddm.conf.d/vbsos.conf"
  "iso/config/includes.chroot/etc/plymouth/plymouthd.conf"
  "iso/config/includes.chroot/usr/share/color-schemes/VBSOSBeta.colors"
  "iso/config/includes.chroot/usr/share/wallpapers/VBSOS/metadata.json"
  "iso/config/includes.chroot/usr/share/plymouth/themes/vbsos/vbsos.plymouth"
  "iso/config/includes.chroot/usr/share/plymouth/themes/vbsos/vbsos.script"
  "iso/config/includes.chroot/etc/calamares/branding/vbsos/branding.desc"
  "iso/config/includes.chroot/usr/local/bin/vbsos-firstrun"
  "iso/config/includes.chroot/etc/xdg/autostart/vbsos-firstrun.desktop"
  "branding/logo/vbsos-logo.svg"
  "tools/make-assets.ps1"
  ".github/workflows/build-iso.yml"
  "scripts/ci-build-iso.sh"
)
for f in "${REQUIRED[@]}"; do
  if [ -f "$f" ]; then ok "$f"; else bad "fichier absent : $f"; fi
done

# --- 8. Listes de paquets : doublons, noms, lignes vides -------------------
section "Listes de paquets"
declare -A seen=()
pkg_dup=0
pkg_badname=0
pkg_lastlist=""
for f in iso/config/package-lists/*.list.chroot; do
  [ -f "$f" ] || continue
  while IFS= read -r line || [ -n "$line" ]; do
    line="$(printf '%s' "$line" | sed 's/[[:space:]]*$//')"
    case "$line" in
      ''|'#'*) continue ;;
    esac
    case "$line" in
      *[!a-z0-9+.-]*)
        pkg_badname=$((pkg_badname + 1))
        bad "nom de paquet suspect « $line » dans $f"
        continue
        ;;
    esac
    key="$line"
    if [ -n "${seen[$key]:-}" ]; then
      if [ "${seen[$key]}" != "$f" ]; then
        pkg_dup=$((pkg_dup + 1))
        warn "« $line » dans $f et ${seen[$key]}"
      fi
    else
      seen[$key]="$f"
    fi
  done < "$f"
done
[ "$pkg_dup" -eq 0 ] && ok "aucun doublon entre les listes"
[ "$pkg_badname" -eq 0 ] && ok "tous les noms de paquets sont plausibles"

# --- 9. Cohérence des assets référencés ------------------------------------
section "Assets référencés"
WALL="iso/config/includes.chroot/usr/share/wallpapers/VBSOS/contents/images/2560x1440.png"
CAL_LOGO="iso/config/includes.chroot/etc/calamares/branding/vbsos/logo.png"
if [ -f "$WALL" ]; then
  ok "$WALL présent"
else
  warn "$WALL absent — lancer tools/make-assets.ps1 (thème par défaut en attendant)"
fi
if [ -f "$CAL_LOGO" ]; then
  ok "$CAL_LOGO présent"
else
  warn "$CAL_LOGO absent — lancer tools/make-assets.ps1 (logo Calamares par défaut)"
fi

# --- 10. auto/config : `noauto` et options dupliquées ----------------------
section "iso/auto/config"
if grep -q 'lb config noauto' iso/auto/config; then
  ok "« lb config noauto » présent"
else
  bad "« lb config noauto » absent (risque de récursion)"
fi
if grep -q -- '--distribution' iso/auto/config; then
  ok "distribution renseignée"
else
  bad "distribution manquante"
fi

# --- 11. auto/build et auto/clean : « noauto » obligatoire ------------------
# Sans `noauto`, live-build se rappelle lui-même en boucle : le premier build
# CI (2026-12-05) s'est terminé sans aucune ISO à cause de ça.
section "iso/auto/build et iso/auto/clean"
if grep -q 'lb build noauto' iso/auto/build; then
  ok "« lb build noauto » présent dans auto/build"
else
  bad "« lb build noauto » absent de iso/auto/build (récursion : aucune ISO produite)"
fi
if grep -q 'lb clean noauto' iso/auto/clean; then
  ok "« lb clean noauto » présent dans auto/clean"
else
  bad "« lb clean noauto » absent de iso/auto/clean (récursion infinie)"
fi

# --- Résumé ----------------------------------------------------------------
printf '\n===========================================================\n'
printf '  ÉCHECS : %d      AVERTISSEMENTS : %d\n' "$FAIL" "$WARN"
printf '===========================================================\n'
if [ "$FAIL" -gt 0 ]; then
  printf '  -> corriger les échecs avant de lancer un build.\n'
  exit 1
fi
if [ "$WARN" -gt 0 ]; then
  printf '  -> build possible, mais les avertissements sont à relire.\n'
fi
exit 0
