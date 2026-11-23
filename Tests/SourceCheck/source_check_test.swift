import Foundation

@main
enum SourceCheckTests {
    static func main() {
        testWorkbenchCanOpenAndReturnFromSourceCheck()
        testModesExposeSpekAndFakinTheFunk()
        testSourceCheckModeSelectionSwitchesBothWays()
        testMetadataContractHasFourteenColumns()
        testColumnWidthsAreBoundedAndIndependent()
        testFolderSidebarUsesSpanishSyntheticDemoFolders()
        testFolderSidebarStartsWithAllMusicSelectedAndCanSelectFolder()
        testFolderSelectionScopesTracksToSelectedFolder()
        print("SourceCheckTests passed")
    }

    private static func testWorkbenchCanOpenAndReturnFromSourceCheck() {
        var navigation = AnalysisWorkbenchNavigationState()
        expect(navigation.destination == .analysis, "the workbench must start on audio analysis")
        navigation.openSourceCheck()
        expect(navigation.destination == .sourceCheck, "the workbench must navigate to Source Check")
        navigation.openAnalysis()
        expect(navigation.destination == .analysis, "the workbench must return to audio analysis")
    }

    private static func testModesExposeSpekAndFakinTheFunk() {
        expect(SourceCheckMode.allCases == [.spek, .fakinTheFunk], "Source Check must expose the Spek and Fakin' The Funk modes")
    }

    private static func testSourceCheckModeSelectionSwitchesBothWays() {
        var selection = SourceCheckModeSelection()
        expect(selection.selectedMode == .spek, "Source Check must default to Spek")
        selection.select(.fakinTheFunk)
        expect(selection.selectedMode == .fakinTheFunk, "the mode control must select Fakin' The Funk")
        selection.select(.spek)
        expect(selection.selectedMode == .spek, "the mode control must switch back to Spek")
    }

    private static func testMetadataContractHasFourteenColumns() {
        expect(SourceCheckColumn.allCases.count == 14, "Fakin' The Funk must expose exactly fourteen metadata columns")
        expect(Set(SourceCheckColumn.allCases.map(\.rawValue)).count == 14, "metadata column identifiers must be unique")
    }

    private static func testColumnWidthsAreBoundedAndIndependent() {
        var first = SourceCheckColumnWidths()
        let second = SourceCheckColumnWidths()
        first.setWidth(-100, for: .name)
        expect(first.width(for: .name) == SourceCheckColumn.name.minimumWidth, "column widths must clamp to their minimum")
        first.setWidth(10_000, for: .artist)
        expect(first.width(for: .artist) == SourceCheckColumn.artist.maximumWidth, "column widths must clamp to their maximum")
        first.setWidth(240, for: .album)
        expect(first.width(for: .album) == 240, "valid width changes should be retained")
        expect(second.width(for: .album) == SourceCheckColumn.album.defaultWidth, "column width state must be isolated between libraries")
    }

    private static func testFolderSidebarUsesSpanishSyntheticDemoFolders() {
        expect(
            SourceCheckFolder.allCases.map(\.label) == ["Toda la música", "Música", "House", "Techno", "Descargas"],
            "the persistent folder sidebar must expose the Spanish synthetic demo folders"
        )
    }

    private static func testFolderSidebarStartsWithAllMusicSelectedAndCanSelectFolder() {
        var navigation = SourceCheckFolderNavigation()
        expect(navigation.selectedFolder == .allMusic, "the folder sidebar must start with all music selected")
        navigation.select(.house)
        expect(navigation.selectedFolder == .house, "selecting a demo folder must update the persistent sidebar selection")
    }

    private static func testFolderSelectionScopesTracksToSelectedFolder() {
        var navigation = SourceCheckFolderNavigation()
        navigation.select(.house)
        expect(navigation.includes(trackFolder: "Música/House"), "the selected folder must include its demo tracks")
        expect(!navigation.includes(trackFolder: "Música/Techno"), "the selected folder must exclude tracks from other folders")
        navigation.select(.music)
        expect(navigation.includes(trackFolder: "Música/Techno"), "the music root must include nested demo folders")
        expect(!navigation.includes(trackFolder: "Descargas"), "the music root must exclude the downloads demo folder")
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        guard condition() else { fatalError(message) }
    }
}
