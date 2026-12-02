#!/usr/bin/env bash
#
# Build the Milano docs and deploy them to the VPS via rsync over SSH.
#
# Usage:
#   ./deploy.sh                 # build + deploy
#   ./deploy.sh --no-build      # deploy the existing ./dist/ without rebuilding
#   ./deploy.sh --dry-run       # show what rsync would change, without uploading
#   ./deploy.sh --force         # skip the branch / uncommitted-changes prompt
#
# SSH_TARGET and DEPLOY_PATH have no defaults: set them in .env, or per run:
#   SSH_TARGET=user@host DEPLOY_PATH=/path/to/milano/ ./deploy.sh
#
set -euo pipefail

# Load local, gitignored config if present (SSH_TARGET, SSH_PORT, DEPLOY_PATH).
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -f "$SCRIPT_DIR/.env" ]]; then set -a; source "$SCRIPT_DIR/.env"; set +a; fi

# --- Configuration ----------------------------------------------------------
# SSH target: either "user@host" or a Host alias from your ~/.ssh/config.
SSH_TARGET="${SSH_TARGET:-CHANGE_ME@docs.uix.store}"
SSH_PORT="${SSH_PORT:-22}"

# Absolute path on the VPS that Nginx serves as /milano/. Must end in /milano/.
# No default on purpose: a fallback could point at the wrong server's folder,
# and rsync --delete would wipe whatever is there.
DEPLOY_PATH="${DEPLOY_PATH:-}"

# Branches that are allowed to deploy without a prompt.
DEPLOY_BRANCHES=(main)

# Safety cap: abort if rsync would delete more than this many server files.
MAX_DELETE=500

# Optional owner:group to set on the deployed files (e.g. www-data:www-data).
# Applied over SSH after the transfer, because macOS's bundled rsync has no
# --chown. Leave empty to keep the uploading user's ownership.
DEPLOY_OWNER="${DEPLOY_OWNER:-}"

# Local build output. The CONTENTS of this dir map to the /milano/ URL,
# because astro.config.mjs sets base: '/milano'. The trailing slash means
# "copy the contents of dist/", not the dist/ folder itself.
DIST_DIR="dist/"
# ----------------------------------------------------------------------------

cd "$SCRIPT_DIR"

DO_BUILD=1
DRY_RUN=0
FORCE=0
RSYNC_EXTRA=()
for arg in "$@"; do
  case "$arg" in
    --no-build) DO_BUILD=0 ;;
    --dry-run)  RSYNC_EXTRA+=(--dry-run --itemize-changes); DRY_RUN=1 ;;
    --force)    FORCE=1 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

if [[ "$SSH_TARGET" == CHANGE_ME@* ]]; then
  echo "Error: set SSH_TARGET in .env (or via env) before deploying." >&2
  exit 1
fi

if [[ -z "$DEPLOY_PATH" ]]; then
  echo "Error: set DEPLOY_PATH in .env (or via env) before deploying." >&2
  exit 1
fi
if [[ "$DEPLOY_PATH" != /*/milano/ ]]; then
  echo "Error: DEPLOY_PATH must be an absolute path ending in /milano/ (got: $DEPLOY_PATH)." >&2
  exit 1
fi

# Warn before deploying from an unexpected branch or with uncommitted changes,
# because the script deploys the working tree as it is, not a commit.
BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)"
WARNINGS=()
if [[ " ${DEPLOY_BRANCHES[*]} " != *" $BRANCH "* ]]; then
  WARNINGS+=("You're on branch '$BRANCH', not one of: ${DEPLOY_BRANCHES[*]}.")
fi
if [[ -n "$(git status --porcelain 2>/dev/null)" ]]; then
  WARNINGS+=("You have uncommitted changes; they will be deployed.")
fi
if [[ ${#WARNINGS[@]} -gt 0 && "$FORCE" -eq 0 && "$DRY_RUN" -eq 0 ]]; then
  printf 'Warning: %s\n' "${WARNINGS[@]}" >&2
  if [[ -t 0 ]]; then
    read -r -p "Deploy anyway? [y/N] " reply
    [[ "$reply" == [yY] ]] || { echo "Aborted." >&2; exit 1; }
  else
    echo "Aborting (not interactive). Re-run with --force to deploy anyway." >&2
    exit 1
  fi
fi

if [[ "$DO_BUILD" -eq 1 ]]; then
  echo "==> Building site..."
  pnpm install --frozen-lockfile
  pnpm build
fi

if [[ ! -d "$DIST_DIR" ]]; then
  echo "Error: $DIST_DIR not found. Run a build first (omit --no-build)." >&2
  exit 1
fi

echo "==> Deploying $DIST_DIR -> $SSH_TARGET:$DEPLOY_PATH (port $SSH_PORT)"
# --delete removes server files that no longer exist locally (renamed/removed
# pages, old hashed assets). This is why a manual SFTP merge leaves stale files.
# --delete-after waits until the new files are in place, so pages that are
# still loading don't lose their old CSS/JS mid-deploy. --max-delete caps the
# damage if DEPLOY_PATH ever points at the wrong folder.
rsync -avz --delete --delete-after --max-delete="$MAX_DELETE" \
  ${RSYNC_EXTRA[@]+"${RSYNC_EXTRA[@]}"} \
  -e "ssh -p $SSH_PORT" \
  "$DIST_DIR" \
  "$SSH_TARGET:$DEPLOY_PATH"

if [[ -n "$DEPLOY_OWNER" && "$DRY_RUN" -eq 0 ]]; then
  echo "==> Setting ownership to $DEPLOY_OWNER"
  ssh -p "$SSH_PORT" "$SSH_TARGET" "chown -R '$DEPLOY_OWNER' '$DEPLOY_PATH'"
fi

echo "==> Done. Verify: curl -I https://docs.uix.store/milano/"
