import re
import unittest
from pathlib import Path


WORKSPACE = Path(__file__).resolve().parents[2] / "App" / "RestorationWorkspaceView.swift"


class RestorationWorkspaceWiringTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.source = WORKSPACE.read_text(encoding="utf-8")

    def test_low_pass_controls_bind_all_three_parameters(self):
        for control, binding in (
            ("TextField", "lowPassCutoffText"),
            ("Picker", "lowPassFFTSize"),
            ("Picker", "lowPassOverlap"),
        ):
            with self.subTest(binding=binding):
                self.assertRegex(self.source, rf'{control}\("[^"]+", [^:]+: \${binding}\)')
        self.assertIn('Button("Previsualizar") { previewLowPass() }', self.source)

    def test_low_pass_preview_uses_the_shared_history_path(self):
        preview = re.search(r"private func previewLowPass\(\) \{(.*?)\n    \}", self.source, re.DOTALL)
        self.assertIsNotNone(preview, "the low-pass button must have a preview action")
        self.assertIn("RestorationSTFTSettings(fftSize: lowPassFFTSize, overlap: lowPassOverlap)", preview[1])
        self.assertIn("RestorationLowPassSettings(framing: framing, cutoffHz: cutoffHz)", preview[1])
        self.assertIn("previewOperation(.lowPass(settings: settings))", preview[1])
        self.assertIn(
            "mutateHistory { try $0.preview(operation, using: RestorationEngineProcessor.process) }",
            self.source,
        )

    def test_engine_errors_show_the_typed_description_and_code(self):
        handler = re.search(r"catch let RestorationHistoryError\.engine\(error\) \{([^}]+)\}", self.source)
        self.assertIsNotNone(handler, "the workspace must surface typed Bridge failures")
        self.assertIn(r"\(error.message)", handler[1])
        self.assertIn(r"\(error.code)", handler[1])

    def test_web_import_picker_is_native_and_scoped(self):
        app = WORKSPACE.parent
        host = (app / "RestorationWebHost.swift").read_text()
        session = (app / "RestorationWebSession.swift").read_text()
        self.assertIn("NSOpenPanel()", host)
        self.assertIn("beginSheetModal", host)
        self.assertIn("importSelected", host)
        self.assertIn("Task.detached", session)
        self.assertIn("RestorationAudio.loadBounded", session)
        loader = (app / "RestorationPreview.swift").read_text()
        self.assertIn("startAccessingSecurityScopedResource", loader)
        self.assertIn("stopAccessingSecurityScopedResource", loader)


if __name__ == "__main__":
    unittest.main()
