# Repository instructions

- Use [the documentation index](docs/README.md) to find the owner of a topic. Update the existing reference when behavior changes and link to it from other pages. Label dated audits and superseded decisions as historical.
- Express what the code does through names, types, and module boundaries. Add a short comment only to explain a non-obvious contract, compatibility requirement, platform quirk, or design decision. Preserve license and attribution notices.
- When correcting a recurring mistake, make the valid use easy through the API or add a focused check for the observable rule. Keep the reason beside the code when the check cannot explain it.
- For Apple builds, testing, and UI work, follow [iosApp/AGENTS.md](iosApp/AGENTS.md).
- Use [SwiftUI previews](tools/ui-preview-ios/README.md#swiftui-vorschau-auf-zuruf) only when the user explicitly requests a preview. Asking how a component or screen looks does not count. Clearly label preview images as examples.
- Verify the app’s appearance only in the running app in the relevant state. If you cannot check it under the [app launch rules](iosApp/AGENTS.md#build-and-verification), report that visual verification is pending.
