"""Stage a verified, unmodified wxGlade release on a Windows runner."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import shutil
import subprocess
import sys
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
INFO = json.loads((HERE / "release.json").read_text())
VERSION = INFO["version"]


def download(path, urls, digest):
    for url in urls:
        print("Downloading", url, flush=True)
        result = subprocess.run(["curl.exe", "-fLsS", "--connect-timeout", "15", "--max-time", "180",
                                 "--retry", "2", "-o", str(path), url])
        if not result.returncode and sha256(path.read_bytes()).hexdigest() == digest:
            print(f"{digest}  {path.name}")
            return
        print("Download failed or SHA-256 mismatch:", url)
    raise RuntimeError(f"No verified download for {path}")


def wheels(target, requirements):
    subprocess.run([sys.executable, "-m", "pip", "install", "--disable-pip-version-check",
                    "--only-binary=:all:", "--no-compile", "--no-deps", "--require-hashes",
                    "--platform", "win_amd64", "--implementation", "cp", "--abi", "cp310",
                    "--python-version", INFO["python"], "--target", str(target),
                    "-r", str(HERE / requirements)], check=True)


def compat(work, root):
    # Export the exact release tree, never the packaging branch's working tree.
    source = work / "source.zip"
    subprocess.run(["git", "-c", "core.autocrlf=false", "archive", "--format=zip",
                    f"--output={source}", INFO["commit"]], check=True)
    with ZipFile(source) as archive:
        archive.extractall(root)
    version = INFO["python"]
    url = f"https://www.python.org/ftp/python/{version}/python-{version}-embed-amd64.zip"
    download(work / "embed.zip", [url], INFO["python_sha256"])
    runtime = root / "python"
    with ZipFile(work / "embed.zip") as archive:
        archive.extractall(runtime)
    (runtime / "python310._pth").write_text("python310.zip\n.\n..\nimport site\n", encoding="ascii")
    wheels(runtime / "Lib/site-packages", "requirements.txt")
    wheels(work / "tools", "build-requirements.txt")
    subprocess.run([runtime / "python.exe", "-B", HERE / "launchers.py", work / "tools"],
                   cwd=root, check=True)
    # Reject even newline-only changes to the application.
    with ZipFile(source) as archive:
        for entry in archive.infolist():
            if not entry.is_dir() and (root / entry.filename).read_bytes() != archive.read(entry):
                raise RuntimeError(f"Modified upstream file: {entry.filename}")


def upstream(work, root):
    name = f"wxGlade-{VERSION}_win_amd64"
    path = f"project/wxglade/wxglade/{VERSION}/{name}.zip"
    download(work / "binary.zip", [
        f"https://downloads.sourceforge.net/{path}",
        f"https://master.dl.sourceforge.net/{path}",
        f"https://sourceforge.net/projects/wxglade/files/wxglade/{VERSION}/{name}.zip/download",
    ], INFO["sourceforge_sha256"])
    with ZipFile(work / "binary.zip") as archive:
        archive.extractall(work)
    (work / name).rename(root)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("variant", choices=("compat", "upstream"))
    parser.add_argument("work", type=Path)
    args = parser.parse_args()
    work = args.work.resolve()
    work.mkdir(parents=True, exist_ok=False)
    root = work / "wxGlade"
    download(work / "help-gui.wxg", [INFO["fixture"]], INFO["fixture_sha256"])
    if args.variant == "compat":
        compat(work, root)
    else:
        upstream(work, root)
    for name in ("wxgladew.exe", "wxglade.exe", "python/python.exe", "LICENSE.txt"):
        if not (root / name).is_file():
            raise FileNotFoundError(root / name)
    if args.variant == "compat":
        shutil.make_archive(f"wxGlade-{VERSION}-win64-portable", "zip", work, root.name)
