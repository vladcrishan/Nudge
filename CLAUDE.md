# Nudge

- **Version**: every change raises the version, in the same PR. Set `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in `Nudge.xcodeproj/project.pbxproj` (both, in Debug and Release) to the same number: patch for fixes, minor for new features, major for breaking changes.
- **Tests**: `make test`. **Install locally**: `make install`.
