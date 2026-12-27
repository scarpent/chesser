#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
PYTHON="$REPO_ROOT/.venv/bin/python"

# Defaults
CHESSER_ENV="development"
DEBUG="true"
PORT="8000"

usage() {
  cat <<EOF
🧩 Chesser dev runner

Usage:
  $(basename "$0") [options]

Options:
  -d    🧪 Demo mode      (CHESSER_ENV=demo,        DEBUG=true)
  -p    🚀 Prod-like mode (CHESSER_ENV=development, DEBUG=false)
  -h    ❓ Show help

-p may be needed for proper refreshing on mobile

EOF
}

while getopts ":dph" opt; do
  case $opt in
    d)
      CHESSER_ENV="demo"
      DEBUG="true"
      ;;
    p)
      CHESSER_ENV="development"
      DEBUG="false"
      ;;
    h)
      usage
      exit 0
      ;;
    \?)
      echo "❌ Invalid option: -$OPTARG" >&2
      echo
      usage >&2
      exit 1
      ;;
  esac
done

MODE_EMOJI="🛠️"
if [[ "$CHESSER_ENV" = "demo" ]]; then
  MODE_EMOJI="🧪"
elif [[ "$DEBUG" = "false" ]]; then
  MODE_EMOJI="🚀"
fi

export DEBUG="$DEBUG"
export CHESSER_ENV="$CHESSER_ENV"

demo_user_exists() {
  # Inline python avoids noisy shell/shell_plus output and is script-friendly.
  "$PYTHON" - <<'PY' >/dev/null 2>&1
import os, django, sys

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "chesser.settings")
django.setup()

from django.contrib.auth import get_user_model
User = get_user_model()

sys.exit(0 if User.objects.filter(username="demo").exists() else 1)
PY
}

echo "$MODE_EMOJI Starting Chesser"
echo "  🌍 CHESSER_ENV=$CHESSER_ENV"
echo "  🪲 DEBUG=$DEBUG"
echo "  📁 REPO_ROOT=$REPO_ROOT"
echo "  🔌 http://0.0.0.0:$PORT"
echo -e "  👀 watchmedo: static/, templates/, chesser/\n"

if [[ "$CHESSER_ENV" == "demo" ]]; then
  "$PYTHON" "$REPO_ROOT/manage.py" migrate --noinput
  if demo_user_exists; then
    echo "🧪 Demo user exists; skipping seed_demo"
  else
    echo "🧪 Seeding demo data"
    "$PYTHON" "$REPO_ROOT/manage.py" seed_demo
  fi
fi

# Re-run collectstatic on every restart because we intentionally use
# production-style static handling (WhiteNoise + hashed manifest)
# instead of Django's default dev static serving.

# Scheduler is started explicitly by the web process (gunicorn/runserver),
# not during management commands or short-lived processes.

# Disable Django autoreloader; watchmedo handles restarts

"$PYTHON" -m watchdog.watchmedo auto-restart \
  --directory=static \
  --directory=templates \
  --directory=chesser \
  --pattern="*.js;*.css;*.html;*.py" \
  --recursive \
  -- bash -c "
    export DEBUG=$DEBUG
    export CHESSER_ENV=$CHESSER_ENV
    \"$PYTHON\" \"$REPO_ROOT/manage.py\" collectstatic --noinput &&
    CHESSER_START_SCHEDULER=false \"$PYTHON\" \"$REPO_ROOT/manage.py\" runserver --noreload --nostatic 0.0.0.0:$PORT
  "
