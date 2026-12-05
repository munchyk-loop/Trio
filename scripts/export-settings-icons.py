#!/usr/bin/env python3
"""Render the Settings row artwork with Xcode's Icon Composer exporter."""

import json
import os
from pathlib import Path
import subprocess


def main():
    repo = Path(__file__).resolve().parents[1]
    developer_directory = os.environ.get("DEVELOPER_DIR") or subprocess.check_output(
        ["xcode-select", "-p"], text=True
    ).strip()
    renderer = (
        Path(developer_directory)
        / "Applications/Icon Composer.app/Contents/Executables/ictool"
    )
    if not renderer.is_file():
        raise SystemExit("Select an Xcode installation that includes Icon Composer.")

    catalog = repo / "Trio/Resources/Assets.xcassets/SettingsRedesign"
    for document in sorted((repo / "Design/SettingsIcons").glob("*.icon")):
        asset_name = document.stem.split("_")[0].replace(" ", "")
        destination = catalog / f"Settings{asset_name}.imageset"
        destination.mkdir(parents=True, exist_ok=True)
        images = []
        for rendition in ("Default", "Dark"):
            filename = f"{rendition.lower()}.png"
            subprocess.run(
                [
                    str(renderer), str(document), "--export-image",
                    "--output-file", str(destination / filename),
                    "--platform", "iOS", "--rendition", rendition,
                    "--width", "96", "--height", "96", "--scale", "1",
                    "--design-generation", "26",
                ],
                check=True,
                stdout=subprocess.DEVNULL,
            )
            image = {"filename": filename, "idiom": "universal", "scale": "3x"}
            if rendition == "Dark":
                image["appearances"] = [{"appearance": "luminosity", "value": "dark"}]
            images.append(image)
        metadata = {"images": images, "info": {"author": "xcode", "version": 1}}
        (destination / "Contents.json").write_text(json.dumps(metadata, indent=2) + "\n")


if __name__ == "__main__":
    main()
