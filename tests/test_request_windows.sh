#!/usr/bin/env bash
# Regression: request-scoped headers must render quota, including 10-second windows,
# and only the windows SAIA reports. The month header is sent only when MOCK_MONTH=1.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/saia-request-windows.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$scratch/bin"
cat > "$scratch/bin/curl" <<'MOCK'
#!/usr/bin/env bash
# Like curl behind an HTTPS proxy.
if [[ "${MOCK_PROXY:-0}" = 1 && " $* " != *' --suppress-connect-headers '* ]]; then
  printf 'HTTP/1.1 200 Connection established\r\n\r\n'
fi
printf 'HTTP/1.1 429 Too Many Requests\r\n'
printf 'x-ratelimit-limit-requests-10s: 2\r\n'
printf 'x-ratelimit-remaining-requests-10s: 2\r\n'
printf 'x-ratelimit-reset-requests-10s: 0\r\n'
printf 'x-ratelimit-limit-requests-hour: 400\r\n'
printf 'x-ratelimit-remaining-requests-hour: 400\r\n'
printf 'x-ratelimit-reset-requests-hour: 0\r\n'
printf 'x-ratelimit-limit-requests-day: 800\r\n'
printf 'x-ratelimit-remaining-requests-day: 0\r\n'
printf 'x-ratelimit-reset-requests-day: 47011\r\n'
if [ "${MOCK_MONTH:-0}" = 1 ]; then
printf 'x-ratelimit-limit-requests-month: 3000\r\n'
printf 'x-ratelimit-remaining-requests-month: 2139\r\n'
printf 'x-ratelimit-reset-requests-month: 2379811\r\n'
fi
printf 'x-ratelimit-scope: user\r\n\r\n{}'
MOCK
chmod +x "$scratch/bin/curl"
run_limits() { (cd "$scratch" && PATH="$scratch/bin:$PATH" SAIA_API_KEY=test bash "$root/saia.sh" limits); }
output=$(MOCK_MONTH=1 run_limits)
printf '%s\n' "$output" | rg -q '10s: +2 / 2 +remaining'
printf '%s\n' "$output" | rg -q 'Hour: +400 / 400 +remaining'
printf '%s\n' "$output" | rg -q 'Day: +0 / 800 +remaining.*resets in'
printf '%s\n' "$output" | rg -q 'Month: +2139 / 3000 +remaining.*resets in'
if printf '%s\n' "$output" | rg -q 'headers are not available'; then exit 1; fi
if printf '%s\n' "$output" | rg -q 'Minute:|N/A'; then echo 'unreported window shown' >&2; exit 1; fi
# Since December 2026 SAIA reports no monthly window.
output=$(run_limits)
printf '%s\n' "$output" | rg -q 'Day: +0 / 800 +remaining.*resets in'
if printf '%s\n' "$output" | rg -q 'Minute:|Month:|N/A'; then echo 'unreported window shown' >&2; exit 1; fi
output=$(MOCK_PROXY=1 run_limits)
if ! printf '%s\n' "$output" | rg -q 'Day: +0 / 800'; then echo 'limits lost behind a proxy' >&2; exit 1; fi
echo 'Request-window quota regression passed'
