extension String {
    var isFileComponent: Bool {
        !isEmpty && self != "." && self != ".." && !contains("/") && !utf8.contains(0)
    }
}
