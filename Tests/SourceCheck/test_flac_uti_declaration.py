import plistlib
import unittest
from pathlib import Path


REPOSITORY_ROOT = Path(__file__).resolve().parents[2]
INFO_PLIST_TEMPLATE = REPOSITORY_ROOT / "App" / "Info.plist.in"


class FLACImportedTypeDeclarationTests(unittest.TestCase):
    def test_app_declares_flac_as_imported_audio_type(self):
        with INFO_PLIST_TEMPLATE.open("rb") as plist_file:
            plist = plistlib.load(plist_file)

        declarations = plist["UTImportedTypeDeclarations"]
        flac = next(
            declaration
            for declaration in declarations
            if declaration["UTTypeIdentifier"] == "org.xiph.flac"
        )
        tags = flac["UTTypeTagSpecification"]

        self.assertIn("public.audio", flac["UTTypeConformsTo"])
        self.assertIn("flac", tags["public.filename-extension"])
        self.assertEqual("audio/flac", tags["public.mime-type"])


if __name__ == "__main__":
    unittest.main()
