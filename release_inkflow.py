import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PUBSPEC = ROOT / "pubspec.yaml"
RELEASES_DIR = ROOT / "releases"


def run(cmd: str) -> None:
    print(f"\n> {cmd}")
    subprocess.run(cmd, shell=True, check=True, cwd=ROOT)


def get_commit_count() -> int:
    try:
        out = subprocess.check_output(["git", "rev-list", "--count", "HEAD"], cwd=ROOT, text=True)
        return max(int(out.strip()), 1)
    except Exception:
        return 1


def read_version() -> str:
    text = PUBSPEC.read_text(encoding="utf-8")
    m = re.search(r"^version:\s*([0-9]+\.[0-9]+\.[0-9]+)", text, re.MULTILINE)
    return m.group(1) if m else "1.0.0"


def bump_version(current: str, bump_type: str) -> str:
    major, minor, patch = map(int, current.split("."))
    if bump_type == "major":
        return f"{major + 1}.0.0"
    if bump_type == "minor":
        return f"{major}.{minor + 1}.0"
    if bump_type == "patch":
        return f"{major}.{minor}.{patch + 1}"
    return current


def write_version(new_version: str, build_num: int) -> None:
    text = PUBSPEC.read_text(encoding="utf-8")
    updated = re.sub(
        r"^version:.*$",
        f"version: {new_version}+{build_num}",
        text,
        flags=re.MULTILINE,
    )
    PUBSPEC.write_text(updated, encoding="utf-8")


def main() -> None:
    if not PUBSPEC.exists():
        sys.exit("Erro: pubspec.yaml não encontrado.")

    current = read_version()
    print(f"Versão atual do inkFlow: v{current}")
    choice = input("Atualizar versão? [p]atch / [m]inor / [M]ajor / [Enter] manter: ").strip()
    new_version = bump_version(current, {"p": "patch", "m": "minor", "M": "major"}.get(choice, "none"))
    build_num = get_commit_count() + 1

    write_version(new_version, build_num)
    print(f"Nova versão no pubspec.yaml: {new_version}+{build_num}")

    run("flutter pub get")
    run("flutter analyze --no-fatal-infos")

    build_local = input("\nCompilar localmente Linux/APK antes de enviar? [1] Apenas Linux | [2] Apenas APK | [3] Ambos | [Enter] Pular (só nuvem): ").strip()
    RELEASES_DIR.mkdir(exist_ok=True)

    if build_local in ("1", "3"):
        run("flutter build linux --release")
        dest_linux = RELEASES_DIR / f"inkFlow-v{new_version}-b{build_num}-linux-x64.tar.gz"
        run(f'tar -czvf "{dest_linux}" -C build/linux/x64/release/bundle .')
        print(f"Linux salvo em: {dest_linux}")

    if build_local in ("2", "3"):
        run("flutter build apk --release")
        apk_src = ROOT / "build" / "app" / "outputs" / "flutter-apk" / "app-release.apk"
        dest_apk = RELEASES_DIR / f"inkFlow-v{new_version}-b{build_num}.apk"
        shutil.copy2(apk_src, dest_apk)
        print(f"APK salvo em: {dest_apk}")

    tag = f"v{new_version}-b{build_num}"
    run("git add -A")
    run(f'git diff --cached --quiet || git commit -m "chore(release): inkFlow {tag}"')
    run(f'git tag -fa "{tag}" -m "inkFlow Release {tag}"')

    push_ans = input(f"\nEnviar commit e tag {tag} para o GitHub (dispara Windows, Linux e APK)? [S/n]: ").strip().lower()
    if push_ans in ("", "s", "y"):
        run("git push --follow-tags")
        print(f"\nEnviado! Acompanhe os builds de Windows, Linux e Android em Actions/Releases no GitHub.")


if __name__ == "__main__":
    main()
