import SwiftUI

/// Browser navigation is independent of the component's local example state.
struct ComponentBrowser: View {
    @State private var search = ""
    @State private var categoryID: String?
    @State private var exampleID: String?
    @State private var prefersDark = false
    @State private var isComparing = true
    @State private var comparisonIDs: Set<String> = []

    init(filter: String? = nil) {
        let arguments = ProcessInfo.processInfo.arguments
        func argument(_ name: String) -> String? {
            guard let index = arguments.firstIndex(of: name), arguments.indices.contains(index + 1) else { return nil }
            return arguments[index + 1]
        }
        let filter = filter ?? argument("--only") ?? "all"
        let page = filter == "all" ? PreviewCatalog.pages.first { $0.name == "stage-detail-portrait-light" }
            : PreviewCatalog.pages.first { $0.matches(filter) }
        let example = page.map { BrowserExample.identifier(for: $0) }
        _exampleID = State(initialValue: example)
        _categoryID = State(initialValue: BrowserCatalog.categories.first { $0.examples.contains { $0.id == example } }?.id)
        _prefersDark = State(initialValue: page?.name.hasSuffix("-dark") ?? false)
        _isComparing = State(initialValue: argument("--view") != "single")
    }

    private var query: String { search.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var categories: [BrowserCategory] {
        BrowserCatalog.categories.filter { !$0.matchingExamples(query).isEmpty }
    }
    private var category: BrowserCategory? { categories.first { $0.id == categoryID } ?? categories.first }
    private var examples: [BrowserExample] { category?.matchingExamples(query) ?? [] }
    private var example: BrowserExample? { examples.first { $0.id == exampleID } ?? examples.first }
    private var comparisonExamples: [BrowserExample] {
        let chosen = examples.filter { comparisonIDs.contains($0.id) }
        if !chosen.isEmpty { return chosen }
        let defaults = [example].compactMap { $0 } + examples.filter { $0.id != example?.id }.prefix(2)
        let ids = Set(defaults.map(\.id))
        return examples.filter { ids.contains($0.id) }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $categoryID) {
                ForEach(["Screens", "Components"], id: \.self) { section in
                    let items = categories.filter { $0.section == section }
                    if !items.isEmpty {
                        Section(section) {
                            ForEach(items) { item in
                                NavigationLink(value: item.id) {
                                    Label(item.title, systemImage: item.icon)
                                }
                                .badge(item.matchingExamples(query).count)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Library")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $search, prompt: "Search library")
            .safeAreaInset(edge: .bottom) {
                Text("\(categories.reduce(0) { $0 + $1.matchingExamples(query).count }) examples")
                    .font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity).padding(12)
                    .background(.bar)
            }
            .navigationSplitViewColumnWidth(min: 240, ideal: 280, max: 340)
        } detail: {
            if let category, let example {
                let page = example.page(dark: prefersDark)
                VStack(spacing: 0) {
                    controls(example: example, page: page)
                    Divider()
                    if isComparing {
                        ComponentComparison(examples: comparisonExamples, dark: prefersDark)
                            .id(category.id)
                    } else {
                        ScrollView([.horizontal, .vertical]) {
                            page.content
                                .frame(width: page.size.width, height: page.size.height)
                                .background(page.name.hasSuffix("-dark") ? Color.black : .white)
                                .padding(24)
                        }
                        .id(page.name)
                    }
                }
                .navigationTitle(category.title)
                .navigationBarTitleDisplayMode(.inline)
                .background(Color(uiColor: .systemGroupedBackground))
            } else {
                ContentUnavailableView("No matching examples", systemImage: "magnifyingglass",
                    description: Text("Try a component name or state."))
            }
        }
        .environment(\.locale, Locale(identifier: "en"))
        .onChange(of: search) { _, _ in
            if let category, let example {
                categoryID = category.id
                exampleID = example.id
            }
        }
        .onChange(of: categoryID) { _, _ in
            exampleID = example?.id
            comparisonIDs = []
        }
    }

    private func controls(example: BrowserExample, page: ComponentGalleryPage) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Picker("View", selection: $isComparing) {
                    Text("Single").tag(false)
                    Text("Compare").tag(true)
                }
                .pickerStyle(.segmented).frame(width: 200)
                Spacer()
                appearanceControl(example: example)
            }
            if isComparing {
                HStack(spacing: 16) {
                    variantsMenu
                    Text("\(comparisonExamples.count) variants · Actual size")
                        .font(.caption).foregroundStyle(.secondary)
                }
            } else {
                HStack(spacing: 16) {
                    Picker("Example", selection: Binding(
                        get: { self.example?.id ?? "" }, set: { exampleID = $0 }
                    )) {
                        ForEach(examples) { Text($0.title).tag($0.id) }
                    }
                    .pickerStyle(.menu)
                    Text("\(Int(page.size.width)) × \(Int(page.size.height)) pt")
                        .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24).padding(.vertical, 12)
    }

    @ViewBuilder
    private func appearanceControl(example: BrowserExample) -> some View {
        let displayed = isComparing ? comparisonExamples : [example]
        if displayed.contains(where: { $0.pages.count > 1 }) {
            Picker("Appearance", selection: $prefersDark) {
                Text("Light").tag(false)
                Text("Dark").tag(true)
            }
            .pickerStyle(.segmented).frame(width: 180)
        } else {
            let hasDark = displayed.contains { $0.page(dark: prefersDark).name.hasSuffix("-dark") }
            let hasLight = displayed.contains { !$0.page(dark: prefersDark).name.hasSuffix("-dark") }
            Label(hasDark && hasLight ? "Fixed appearances" : hasDark ? "Dark only" : "Light only", systemImage: "circle.lefthalf.filled")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private var variantsMenu: some View {
        Menu {
            ForEach(examples) { item in
                let selected = Set(comparisonExamples.map(\.id))
                Toggle(item.title, isOn: Binding(
                    get: { comparisonExamples.contains { $0.id == item.id } },
                    set: { included in
                        var ids = Set(comparisonExamples.map(\.id))
                        if included {
                            ids.insert(item.id)
                        } else if ids.count > 1 {
                            ids.remove(item.id)
                        }
                        comparisonIDs = ids
                    }
                ))
                .disabled(selected.count == 1 && selected.contains(item.id))
            }
            Divider()
            Button("Select all") { comparisonIDs = Set(examples.map(\.id)) }
            Button("Reset selection") { comparisonIDs = [] }
        } label: {
            Label("Variants", systemImage: "checklist")
        }
    }
}
