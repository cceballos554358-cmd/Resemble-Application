# Agent Instructions

## Package Manager
- Use Flutter/Dart; manage dependencies in `pubspec.yaml` and keep `pubspec.lock` synchronized.
- Run `flutter pub get` after changing dependencies.
- Check package maintenance, compatibility, and existing alternatives before adding dependencies.

## Project Structure
- `lib/views/`: screens and reusable widgets.
- `lib/providers/`, `controllers/`, `repositories/`, and `services/`: state, coordination, persistence, and integrations.
- Follow existing provider/controller/repository patterns; avoid duplicating feature logic.
- Keep changes focused, preserve existing behavior, and split files only when it improves clarity.

## File-Scoped Commands
| Task | Command |
|------|---------|
| Format Dart | `dart format path/to/file.dart` |
| Analyze Dart | `flutter analyze path/to/file.dart` |
| Test | `flutter test test/path_to_test.dart` |
| Full tests | `flutter test --no-pub` |
| Debug APK | `flutter build apk --debug` |

## Key Conventions
- Inspect existing implementations and related call sites before editing.
- Keep UI, business logic, and data access in their existing layers.
- Surface actionable errors; do not silently swallow failures or fabricate success.
- Add focused tests for new behavior and run relevant analysis, tests, and builds.
- Check package documentation and compatibility before dependency changes; do not update dependencies broadly.
- For meaningful changes, add a dated `CHANGELOG.md` entry with what, why, affected files, and test results; newest first and avoid duplicates.
- Keep the app release version in `pubspec.yaml`; do not bump it for routine code changes.
- Protect credentials and private data; do not commit secrets or generated build artifacts.
- Review the working tree before changes and commits; use focused commits and do not rewrite shared history.

## Commit Attribution
AI commits MUST include:
`Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>`
