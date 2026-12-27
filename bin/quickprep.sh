#!/bin/bash

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"

uv run --project "$REPO_ROOT" ruff check --fix "$REPO_ROOT"
uv run --project "$REPO_ROOT" ruff format "$REPO_ROOT"
