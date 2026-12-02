"""Publish a tested mod ZIP or update listing details using Factorio's APIs."""

import argparse
import hashlib
import json
import os
import secrets
import time
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import urlparse
from urllib.request import HTTPRedirectHandler, Request, build_opener
from zipfile import ZipFile

from prepare_release import version_tuple

ROOT = Path(__file__).resolve().parents[1]
PORTAL = "https://mods.factorio.com"


class PortalError(RuntimeError):
    pass


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        # Never forward a bearer token or signed upload URL to redirects.
        return None


def multipart(fields, file=None):
    boundary = "pylights-" + secrets.token_hex(16)
    chunks = []
    for name, value in fields:
        chunks.extend([
            f"--{boundary}\r\nContent-Disposition: form-data; name=\"{name}\"\r\n\r\n".encode(),
            str(value).encode("utf-8"), b"\r\n",
        ])
    if file:
        name, path, mime = file
        if any(c in path.name for c in '"\r\n'):
            raise PortalError("Invalid upload filename")
        chunks.extend([
            f"--{boundary}\r\nContent-Disposition: form-data; name=\"{name}\"; filename=\"{path.name}\"\r\nContent-Type: {mime}\r\n\r\n".encode(),
            path.read_bytes(), b"\r\n",
        ])
    chunks.append(f"--{boundary}--\r\n".encode())
    return b"".join(chunks), f"multipart/form-data; boundary={boundary}"


def request_json(url, *, fields=None, file=None, key=None, allow_missing=False):
    headers = {"User-Agent": "pyLights-release-automation", "Accept": "application/json"}
    data = None
    if fields is not None or file is not None:
        data, content_type = multipart(fields or [], file)
        headers["Content-Type"] = content_type
    if key:
        if urlparse(url).netloc != "mods.factorio.com":
            raise PortalError("Refusing to send API key outside the mod portal")
        headers["Authorization"] = f"Bearer {key}"
    try:
        with build_opener(NoRedirect()).open(Request(url, data=data, headers=headers), timeout=60) as response:
            result = json.load(response)
    except HTTPError as exc:
        if allow_missing and exc.code == 404:
            return None
        # Do not log response bodies, request headers or signed URLs.
        raise PortalError(f"Portal request failed: HTTP {exc.code}") from None
    except (URLError, TimeoutError, ValueError):
        raise PortalError("Portal request failed or returned invalid JSON") from None
    if not isinstance(result, dict):
        raise PortalError("Unexpected portal response")
    if result.get("error"):
        raise PortalError("Portal rejected the request; check API key permissions and mod state")
    return result


def key_for(action):
    names = {
        "upload": "FACTORIO_MOD_API_KEY",
        "create": "FACTORIO_MOD_PUBLISH_API_KEY",
        "edit": "FACTORIO_MOD_EDIT_API_KEY",
    }
    name = names[action]
    key = os.environ.get(name)
    if not key:
        raise PortalError(f"Missing {name} GitHub Actions secret")
    return key


def package_info(path):
    with ZipFile(path) as archive:
        info = json.loads(archive.read(f"{path.stem}/info.json"))
        changelog = archive.read(f"{path.stem}/changelog.txt").decode()
    if path.stem != f'{info["name"]}_{info["version"]}':
        raise PortalError("ZIP filename does not match its metadata")
    if changelog.splitlines()[1] != f'Version: {info["version"]}':
        raise PortalError("ZIP changelog does not match its version")
    if info["name"] != json.loads((ROOT / "info.json").read_text())["name"]:
        raise PortalError("ZIP is not this repository's mod")
    return info


def details(root=ROOT):
    info = json.loads((root / "info.json").read_text(encoding="utf-8"))
    data = json.loads((root / "portal/metadata.json").read_text(encoding="utf-8"))
    allowed = {"category", "tags", "license", "homepage", "source_url"}
    if set(data) - allowed:
        raise PortalError("Unsupported portal metadata field")
    fields = [
        ("mod", info["name"]), ("title", info["title"]),
        ("summary", info["description"]),
        ("description", (root / "portal/description.md").read_text(encoding="utf-8")),
        ("faq", (root / "portal/faq.md").read_text(encoding="utf-8")),
    ]
    for name, value in data.items():
        if name == "tags":
            fields.extend((name, tag) for tag in value)
        else:
            fields.append((name, value))
    return fields


def listing(name):
    # The public listing is CDN-cached for up to 900 seconds. Use a
    # fresh URL for release eligibility and post-upload verification.
    return request_json(f"{PORTAL}/api/mods/{name}?_pylights_release_check={time.time_ns()}", allow_missing=True)


def release_status(path, create, require_key=True):
    info = package_info(path)
    name, version = info["name"], info["version"]
    remote = listing(name)
    if remote is None:
        if not create:
            raise PortalError("Mod listing not found; publish the first version separately before running the update workflow")
        if require_key:
            key_for("create")
        return "create", info
    if any(version_tuple(r["version"]) > version_tuple(version) for r in remote["releases"]):
        raise PortalError("A newer release is already published")
    for release in remote["releases"]:
        if release["version"] == version:
            if release.get("sha1") != hashlib.sha1(path.read_bytes()).hexdigest():
                raise PortalError("This version is already published with different ZIP bytes")
            print(f"{name} {version} already published with identical ZIP bytes")
            return "existing", info
    if create:
        raise PortalError("Mod listing already exists; omit --create for updates")
    if require_key:
        key_for("upload")
    return "upload", info


def check_base(version):
    name = json.loads((ROOT / "info.json").read_text())["name"]
    remote = listing(name)
    if not remote or not remote["releases"]:
        raise PortalError("No published base release; complete first publication separately")
    latest = max((r["version"] for r in remote["releases"]), key=version_tuple)
    if version != latest:
        raise PortalError(f"Repository version {version} differs from published {latest}; resolve the unfinished release before incrementing")
    return latest


def upload_url(result):
    url = result.get("upload_url", "")
    parsed = urlparse(url)
    if parsed.scheme != "https" or not parsed.hostname or parsed.username or parsed.password:
        raise PortalError("Portal returned an unsafe upload URL")
    return url


def publish(path, create):
    status, info = release_status(path, create)
    if status == "existing":
        return
    name, version = info["name"], info["version"]
    initial = status == "create"
    endpoint = "mods/init_publish" if initial else "mods/releases/init_upload"
    result = request_json(f"{PORTAL}/api/v2/{endpoint}", fields=[("mod", name)], key=key_for(status))
    fields = [(k, v) for k, v in details() if k in {"description", "category", "license", "source_url"}] if initial else []
    result = request_json(upload_url(result), fields=fields, file=("file", path, "application/zip"))
    if result.get("success") is not True:
        raise PortalError("Portal did not confirm the upload")
    print(f"Portal accepted {name} {version}")
    expected_sha1 = hashlib.sha1(path.read_bytes()).hexdigest()
    for attempt in range(7):
        try:
            remote = listing(name)
        except PortalError:
            remote = None
        for release in remote["releases"] if remote else []:
            if release["version"] != version:
                continue
            if release.get("sha1") != expected_sha1:
                raise PortalError("Published version has different ZIP bytes")
            print(f"Verified {name} {version} on the portal")
            return
        if attempt < 6:
            time.sleep(2 ** attempt)
    raise PortalError("Upload was accepted but listing verification is pending; retry current without bumping")


def update_details(apply):
    fields = details()
    if not apply:
        print(json.dumps(fields, indent=2))
        print("Preview only: no portal changes made")
        return
    result = request_json(f"{PORTAL}/api/v2/mods/edit_details", fields=fields, key=key_for("edit"))
    if result.get("success") is not True:
        raise PortalError("Portal did not confirm the information update")
    print("Portal information updated")


def add_image(path):
    path = Path(path).resolve()
    if not path.is_relative_to(ROOT / "portal") or not path.is_file() or path.suffix.lower() not in {".png", ".jpg", ".jpeg"}:
        raise PortalError("Select an existing PNG or JPEG under portal/")
    mod = json.loads((ROOT / "info.json").read_text())["name"]
    result = request_json(f"{PORTAL}/api/v2/mods/images/add", fields=[("mod", mod)], key=key_for("edit"))
    mime = "image/png" if path.suffix.lower() == ".png" else "image/jpeg"
    result = request_json(upload_url(result), file=("image", path, mime))
    if not result.get("id"):
        raise PortalError("Portal did not confirm image upload")
    print(f"Gallery image uploaded: {result['id']}")


def main():
    parser = argparse.ArgumentParser()
    sub = parser.add_subparsers(dest="command", required=True)
    for command in ("preflight", "publish"):
        release = sub.add_parser(command)
        release.add_argument("archive", type=Path)
        release.add_argument("--create", action="store_true")
        if command == "preflight":
            release.add_argument("--public", action="store_true", help="Check eligibility without credentials")
    base = sub.add_parser("check-base")
    base.add_argument("version")
    edit = sub.add_parser("information")
    edit.add_argument("--apply", action="store_true")
    gallery = sub.add_parser("add-image")
    gallery.add_argument("path")
    args = parser.parse_args()
    try:
        if args.command == "preflight":
            status, _ = release_status(args.archive, args.create, require_key=not args.public)
            print(status)
        elif args.command == "check-base":
            print(check_base(args.version))
        elif args.command == "publish":
            publish(args.archive, args.create)
        elif args.command == "information":
            update_details(args.apply)
        else:
            add_image(args.path)
    except (PortalError, OSError, ValueError, KeyError) as exc:
        parser.exit(1, f"Error: {exc}\n")


if __name__ == "__main__":
    main()
