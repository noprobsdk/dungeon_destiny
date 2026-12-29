# shellcheck shell=bash
# Loads what the dev tools need into the current shell (FR-00006):
#   - the credentials in ~/.config/dungeon-destiny/cloudflare.env;
#   - pnpm on PATH, from its standalone install in ~/.local/share/pnpm;
#   - the R2 address and the Terraform variables (AGENTS.md, Terraform);
#   - the repository root as the working folder.
# It prints no values. Source it; do not run it:
#
#   source devops/env.sh        # from the repository root
#   source /mnt/e/dungeon_destiny/devops/env.sh   # from anywhere

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  echo "Source this file instead of running it: source devops/env.sh" >&2
  exit 2
fi

dd_env_file="${DD_CREDENTIALS_FILE:-$HOME/.config/dungeon-destiny/cloudflare.env}"
if [ ! -r "$dd_env_file" ]; then
  echo "The credential file $dd_env_file is missing; run devops/onboarding.sh." >&2
  unset dd_env_file
  return 1
fi
# shellcheck disable=SC1090
source "$dd_env_file"
unset dd_env_file

export PNPM_HOME="${PNPM_HOME:-$HOME/.local/share/pnpm}"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PNPM_HOME:$PATH" ;;
esac

export AWS_ENDPOINT_URL_S3="https://${CLOUDFLARE_ACCOUNT_ID:-}.r2.cloudflarestorage.com"
export TF_VAR_cloudflare_account_id="${CLOUDFLARE_ACCOUNT_ID:-}"
export TF_VAR_studio_superadmin_email="${STUDIO_SUPERADMIN_EMAIL:-}"

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || return 1
echo "Dungeon Destiny dev environment loaded in $PWD."
