#!/usr/bin/env python3
"""Create and sign the exact release feed/archives; private keys never enter argv."""
import base64
import datetime
import hashlib
import os
from pathlib import Path
import plistlib
import subprocess
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent
DIST = ROOT / "dist"
SPARKLE = "http://www.andymatuschak.org/xml-namespaces/sparkle"
TOOL = ROOT / ".build/artifacts/sparkle/Sparkle/bin/sign_update"
ACCOUNT = "io.github.eorfeorf.AltTabForMac"


def sign(path, *, verify=False, signature=None):
    args = [str(TOOL)]
    private_key = os.environ.get("SPARKLE_PRIVATE_KEY")
    if not private_key and os.environ.get("SPARKLE_PRIVATE_KEY_FILE"):
        private_key = Path(os.environ["SPARKLE_PRIVATE_KEY_FILE"]).read_text().strip()
    if private_key:
        # Validate without printing it. The signing tool reads the secret via stdin.
        if len(base64.b64decode(private_key.strip(), validate=True)) not in (32, 96):
            raise ValueError("Invalid Sparkle private key format")
        args += ["--ed-key-file", "-"]
    else:
        args += ["--account", ACCOUNT]
    if verify:
        args += ["--verify", str(path)]
        if signature:
            args.append(signature)
    else:
        args += ["-p", str(path)]
    result = subprocess.run(args, input=private_key, text=True, capture_output=True)
    if result.returncode:
        raise RuntimeError("Sparkle signature operation failed: " + result.stderr.strip())
    return result.stdout.strip()


def main():
    with (ROOT / "Resources/Info.plist").open("rb") as stream:
        info = plistlib.load(stream)
    version = info["CFBundleShortVersionString"]
    archive = DIST / f"AltTabForMac-{version}-universal.zip"
    dmg = DIST / f"AltTabForMac-{version}-universal.dmg"
    signature = sign(archive)
    sign(archive, verify=True, signature=signature)
    subprocess.run(["swift", str(ROOT / "scripts/verify-update.swift"), str(archive), signature, info["SUPublicEDKey"]], check=True)
    ET.register_namespace("sparkle", SPARKLE)
    rss = ET.Element("rss", version="2.0")
    channel = ET.SubElement(rss, "channel")
    ET.SubElement(channel, "title").text = "AltTabForMac Updates"
    ET.SubElement(channel, "link").text = "https://github.com/eorfeorf/AltTabForMac/releases"
    ET.SubElement(channel, f"{{{SPARKLE}}}bundleIdentifier").text = info["CFBundleIdentifier"]
    item = ET.SubElement(channel, "item")
    ET.SubElement(item, "title").text = f"AltTabForMac {version}"
    ET.SubElement(item, f"{{{SPARKLE}}}version").text = info["CFBundleVersion"]
    ET.SubElement(item, f"{{{SPARKLE}}}shortVersionString").text = version
    ET.SubElement(item, f"{{{SPARKLE}}}minimumSystemVersion").text = "14.0.0"
    ET.SubElement(item, "pubDate").text = datetime.datetime.now(datetime.timezone.utc).strftime("%a, %d %b %Y %H:%M:%S %z")
    ET.SubElement(item, "link").text = f"https://github.com/eorfeorf/AltTabForMac/releases/tag/v{version}"
    ET.SubElement(item, "description").text = "<p>AltTabForMacの更新です。詳しい変更点はリリースページをご覧ください。</p>"
    ET.SubElement(item, "enclosure", {
        "url": f"https://github.com/eorfeorf/AltTabForMac/releases/download/v{version}/{archive.name}",
        "length": str(archive.stat().st_size), "type": "application/octet-stream",
        f"{{{SPARKLE}}}edSignature": signature,
    })
    feed = DIST / "appcast.xml"
    ET.indent(rss)
    ET.ElementTree(rss).write(feed, encoding="utf-8", xml_declaration=True)
    sign(feed)
    sign(feed, verify=True)
    # Signing embeds data into the feed, so checksums are written only afterwards.
    with (DIST / "SHA256SUMS.txt").open("w") as stream:
        for file in (archive, dmg, feed):
            stream.write(f"{hashlib.sha256(file.read_bytes()).hexdigest()}  {file.name}\n")
    print(f"Signed and verified update archive and feed for {version}")


if __name__ == "__main__":
    main()
