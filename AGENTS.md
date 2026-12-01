# Repository instructions

- Use [the documentation index](docs/README.md) to find the owner of a topic. Update the existing reference when behavior changes and link to it from other pages. Label dated audits and superseded decisions as historical.
- Express what the code does through names, types, and module boundaries. Add a short comment only to explain a non-obvious contract, compatibility requirement, platform quirk, or design decision. Preserve license and attribution notices.
- When correcting a recurring mistake, make the valid use easy through the API or add a focused check for the observable rule. Keep the reason beside the code when the check cannot explain it.
- For Apple builds, testing, and UI work, follow [iosApp/AGENTS.md](iosApp/AGENTS.md).
- When asked how a SwiftUI component looks now, render the matching scene from the current checkout with the [native preview host](tools/ui-preview-ios/README.md#swiftui-vorschau-auf-zuruf) and embed the fresh PNG in the reply.
