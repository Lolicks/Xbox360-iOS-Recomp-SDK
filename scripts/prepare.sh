set -euo pipefail
bash toolchains/linux.sh
bash tests/check.sh
bash graphics/translate.sh
