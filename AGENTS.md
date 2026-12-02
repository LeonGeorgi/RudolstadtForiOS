# Coding agent instructions

These instructions apply across RudolstadtKMP. Read the more specific `AGENTS.md`
files for directories you work in, especially `iosApp/AGENTS.md` and `design/AGENTS.md`.
Use this file for shared working rules; keep detailed setup and domain explanations
in the linked project documentation.

## Project map

- `shared/`: Kotlin Multiplatform domain models, rules, controllers, shared state and festival resources.
- `iosApp/`: native Apple UI, SDK integration, persistence adapters, Watch and widgets.
- `androidApp/`: native Android UI and platform adapters.
- `firebase/`: backend functions and access rules for account and profile features.
- `scripts/`: data imports, analysis and development tools; see `scripts/README.md`.
- `website/`: support and privacy website.
- `docs/adr/`: architecture decisions. Read relevant decisions and their explicit replacements before changing boundaries.
- `docs/agents/`: issue tracking, triage and domain documentation conventions.

## Product contracts

- Keep shared models and domain rules in `shared`; follow the existing native integration boundaries.
- Preserve personal data, persisted formats and recoverable errors. Consider migration, offline operation, retries, account changes and partial failure when changing persistence or synchronization.
- Preserve confirmed programme data when updates fail. Keep remote, cached, bundled, archived and preview data distinguishable; unknown source values must remain unknown.
- Follow current privacy and sharing contracts in the relevant ADRs. Keep credentials and private profile data out of logs and fixtures.
- Keep user-facing text localized in German and English. Preserve accessibility and supported platform versions.

## Working approach and code quality

- Confirm the checkout, assigned branch and `git status --short`. Preserve existing user changes and unrelated files.
- Read the affected implementation, its callers and nearby tests before editing. Define the observable outcome and how to verify it.
- Resolve routine choices from repository evidence. Ask only when a missing decision or prerequisite blocks useful progress; reuse authorization already supplied by the user.
- Make the smallest coherent change that fully solves the requested problem. Keep cleanup tied to that change.
- Prefer direct, explicit code with clear names and responsibilities. Introduce abstractions, configuration or dependencies for a demonstrated need in the current task.
- Keep one authoritative representation of each piece of state. Reuse existing boundaries instead of adding parallel model or service hierarchies.
- Keep changes readable and focused; line count, class count and method length are signals, not acceptance criteria.
- Respect platform-specific execution and build rules. Explain material conflicts with an existing contract or ADR before implementing a different design.

## Independent review for simplicity and maintainability

After implementing code, use a separate reviewer subagent with a fresh context
when subagents are available. Give it the requirement, current diff, relevant
project constraints, test results and access to affected callers. Its task is
read-only. Documentation-only changes need a final diff review.

The reviewer checks correctness as well as:

- unnecessary abstractions, indirection, generalization, configuration and dependencies;
- duplicated logic or state, unclear ownership and difficult data flow;
- scope expansion and tests that mirror implementation without protecting useful behavior.

Every finding must identify a file and line, explain a concrete consequence,
and propose a simpler alternative or actionable correction. Account for required
compatibility, error handling and existing architectural boundaries. Zero relevant
findings is a valid result; hypothetical future requirements are not evidence.

The implementing agent evaluates each substantive finding: fix it or give a
specific reason for keeping the design. Recheck affected code after fixes and
rerun checks invalidated by those changes. Report unresolved findings explicitly.
If subagents are unavailable, perform a self-review and clearly report that an
independent review was not performed. Never present self-review as independent.

## Verification

Choose checks that exercise the changed behavior. For non-trivial behavior changes,
add a focused regression test that can detect the failure. Match test effort to
the change; documentation-only edits do not require application builds.

Commands below run from the repository root; prerequisites are in the linked docs.
Use the repository's pinned tools and lockfiles.

| Area | Relevant checks |
| --- | --- |
| Shared Kotlin | `./gradlew :shared:jvmTest`; narrow with `--tests` when appropriate. |
| Kotlin formatting | `./gradlew checkKotlinFormat`; keep formatting changes within the task. |
| Android | `./gradlew :androidApp:testDebugUnitTest`; use `:androidApp:assembleDebug`, `:androidApp:lintDebug` and `:shared:verifyAndroidResources` when relevant. See `androidApp/README.md`. |
| Apple | Follow `iosApp/AGENTS.md`: targeted `Unit Tests` / `Fast Tests`, separate DerivedData, and its simulator/build authorization rules. Requires macOS and Xcode. |
| Backend | Follow `docs/firebase-friends.md` and the test scripts in `firebase/functions/package.json`; include emulator tests for affected access rules or backend integration. |
| Tooling / website | Use the relevant checks in `scripts/README.md`, `website/README.md` and `.github/workflows/tooling-tests.yml`. |

Inspect actual results and test counts. Distinguish passed, failed, skipped,
unrun and reused results. Diagnose failures; report evidence of baseline failures
separately. Preserve assertions and checks rather than weakening them to pass.
When a platform or credential is unavailable, complete independent checks and
report the exact remaining verification.

## Issue work

Use GitHub Issues in `LeonGeorgi/RudolstadtForiOS`. Read
`docs/agents/issue-tracker.md` before tracker operations and
`docs/agents/triage-labels.md` before triage.

- Agent-created issues start with `needs-approval`; only the user grants approval.
- Implement issue work only when approved and unblocked. A user's explicit request to implement a specific issue counts as approval; update its labels accordingly.
- Triage readiness does not grant implementation approval.
- Use native sub-issues and blocked-by relationships, plus the project's priority and type labels.
- For authorized issue work, maintain `status:in-progress`, material progress and completion state according to the tracker convention.

## Handoff

Review the final diff and working-tree status. Report the resulting behavior,
relevant verification, independent review outcome and material remaining gaps.
Separate completed changes from proposals and checks that still need to run.
