# PrinceClockIn: agent instructions

Everything in this repository is public: code, docs, commit messages, issues and pull requests.

- **Nothing personal or employer-specific.** No real organisation's SSO session names, Databricks
  hosts, AWS account IDs, profile names or machine names, in code, tests, fixtures, docs or
  commits. Use placeholders: `dev`, `prod`, `analytics-dev`, `example.cloud.databricks.com`.
- **The design is the authority:** `docs/superpowers/specs/2026-11-17-princeclockin-design.md`.
  A change that makes it untrue updates it in the same commit.
- **Privacy is a product feature.** No telemetry, analytics, crash reporting or SDK that collects
  any of them. A token, client secret or shell-environment value is never stored, logged, shown or
  sent; the design's "Running logins" section has the exact rules for the AWS cache file.
- **Logins never run through a shell string.** Run `aws`, `databricks`, `gcloud` and `az` as an
  executable plus an argument list, so a session, profile, account or tenant name can't inject a
  command.
- **Changes land through a pull request**, with signed commits. The AI review comments on each
  ready pull request push the maintainer makes; a fork's, a draft or a bot's gets none.
- **macOS jobs run on the maintainer's self-hosted pools**, a fresh macOS VM per job with no
  secrets on CI jobs and no local network: CI on `prince-clockin-macos` (Xcode 27.3), CodeQL's Swift
  scan on `prince-clockin-codeql` (Xcode 26.5). A fork's pull request gets no macOS run: the pools
  refuse its job. The release's test job and its build, signing and update-host upload job run in
  `prince-clockin-macos` too; its GitHub release job runs on `ubuntu-24.04`. No macOS job goes to a
  GitHub-hosted runner, and none is moved back. Every action is pinned by full commit SHA, except
  the AI review (`.github/workflows/ai-review.yml`): it calls
  `princelundgren/prince-ai-review-workflow/.github/workflows/ai-review.yml@v1` at its
  moving `v1` tag, since only that repository's maintainer can move its `v*` tags and each release
  then reaches this repository without a pull request here.
- **Build and test** from the repository root:
  - `swift test --package-path PrinceClockInCore`
  - `scripts/install-xcodegen.sh`, then in `PrinceClockIn/`:
    `../build/tools/xcodegen/bin/xcodegen generate` and
    `xcodebuild -scheme PrinceClockIn -configuration Debug -derivedDataPath ../build/DerivedData CODE_SIGNING_ALLOWED=NO build`.
    The `.xcodeproj` is generated from `PrinceClockIn/project.yml` and not committed.
- **Dependencies:** Dependabot covers GitHub Actions only. XcodeGen, pinned with its checksum in
  `scripts/install-xcodegen.sh`, and Sparkle, pinned by commit in `PrinceClockIn/project.yml`, are checked
  against their latest releases, with the release notes read, before each release. A Sparkle bump
  also copies its `LICENSE` over `PrinceClockIn/PrinceClockIn/ThirdPartyNotices.txt`.
