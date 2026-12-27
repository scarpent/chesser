#!/bin/bash

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

uv run --project "$REPO_ROOT" black "$REPO_ROOT"
uv run --project "$REPO_ROOT" isort "$REPO_ROOT"
uv run --project "$REPO_ROOT" flake8 "$REPO_ROOT"
