# Changelog

All notable changes to this project are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project aims to
follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.2] - 2026-12-22

### Fixed

- `limits` works behind an HTTP proxy. It read the proxy's reply instead of SAIA's and reported that
  rate limit headers were not available.

## [1.0.1] - 2026-12-22

### Changed

- `limits` lists only the quota windows SAIA reports. SAIA no longer sends minute or monthly limits,
  so those rows are gone instead of showing `N/A`; they return if SAIA reports them again.

## [1.0.0] - 2026-11-03

First tagged release of the standalone Bash client.

### Fixed

- Recognize SAIA's current request-scoped quota headers, including the 10-second window,
  and display the remaining hourly, daily and monthly requests with their reset times.
- Stop model probes when a request-scoped quota window is exhausted, as well as on HTTP 429.
- The human-readable `models --probe` table now runs its jq projection in null-input mode, so the
  catalogue and probe JSON passed as arguments render even when standard input is empty.

### Added

- `models --probe` sends one small chat-completion request per listed model and reports the
  returned model, runtime fingerprint, latency, and probe status alongside SAIA's catalogue
  metadata. `models --probe <model>` probes only the named model. Probes run serially with seven
  seconds between requests and stop when a 429 or exhausted rate-limit window is reported; each
  completion still consumes one inference request.
- `models` now reports the metadata SAIA returns beyond the OpenAI model schema: the per-model
  `demand` figure for the deployment behind a model, its serving `status`, and the input modalities
  it accepts. Sorted by demand, so the contended deployments are at the top.
- `models --json` emits the raw model entries for scripting.
- `models --short` (`-s`, `--ids`) prints the plain id list.

### Changed

- **BREAKING:** `models` prints the metadata table instead of a bare id list. Scripts that parsed
  the ids want `models --short`. The metadata is the reason to run the command interactively, so it
  should not need a flag; the pipeline form is the one worth spelling out.

### Notes

- Fields absent from a response degrade to `-` rather than breaking the table, so the client still
  renders against a gateway or proxy that implements only the standard OpenAI schema.

## History before this changelog

Earlier work is recorded in the git log rather than here. The notable entries, by date:

- 2026-08: endpoint selection with `-e`/`--endpoint` and `SAIA_ENDPOINT`, accepted either before or
  after a subcommand, covering Academic Cloud, GWDG SAIA and any compatible gateway URL.
- 2026-08: rate-limit reset times shown by default for an active quota, and humanised; reset
  assigned to the exhausted quota window.
- 2026-08: automatic macOS Keychain fallback for `SAIA_API_KEY`.
- 2026-05: initial release — a single-file Bash client over the SAIA API covering models, limits,
  document conversion, embeddings, audio, chat, completion, image generation and Arcana queries.
