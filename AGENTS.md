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
- **Changes land through a pull request**, with signed commits. The Claude review comments on each
  pull request a person opens from a branch of this repository, once it is out of draft; a fork's
  or a bot's gets none.
- **CI runs on the maintainer's self-hosted pool `prince-clockin-macos`**, a fresh macOS VM per
  job with Xcode 27.2, no secrets and no local network. A fork's pull request runs on GitHub's
  `xcode-27` instead. The release's build, signing and upload jobs and CodeQL run on GitHub-hosted
  runners; the release's test job reuses CI, in the pool. Every action is pinned by full commit
  SHA, except the Claude review: it calls the shared reusable workflow at its moving `v2` tag,
  since only that repository's maintainer can move its `v*` tags and each release then reaches
  this repository without a pull request here.
  The Gemini review, which runs only when the maintainer adds the `gemini-review` label, calls its
  shared workflow at a moving `v1` tag the same way.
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
