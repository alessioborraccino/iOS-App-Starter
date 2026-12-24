import Testing

@testable import UI

@Suite struct SplitPresentationTests {
    @Test
    func `given a narrow window, when both columns cannot fit, then navigation stays compact`() {

        let layout = SplitPresentation(width: 640, minimumColumnWidth: 320, isExpanded: false)
        #expect(!layout.supportsSplit)
    }

    @Test
    func `given the minimum split width, when allocating columns, then both panes fit beside the divider`() {

        let layout = SplitPresentation(width: 641, minimumColumnWidth: 320, isExpanded: false)
        #expect(layout.supportsSplit)
        #expect(layout.primaryWidth == 320)
    }

    @Test
    func `given a wide window, when expanding detail, then the primary pane is hidden`() {

        let layout = SplitPresentation(width: 950, minimumColumnWidth: 320, isExpanded: true)
        #expect(layout.supportsSplit)
        #expect(layout.primaryWidth == 0)
    }
}
