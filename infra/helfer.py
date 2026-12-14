#!/usr/bin/env python3
"""Server-Helfer (ADR-092): führt Aufträge der Web-Oberfläche aus, die Root brauchen.

Die API läuft ohne Root im Container. Für Sicherungsziel (auch Storage Box), Probesicherung, automatische
Updates und das Sicherungspasswort legt sie einen Auftrag als JSON-Datei in
infra/state/auftraege; nur diesen Ordner darf sie beschreiben. Eine systemd-Path-Unit
(von infra/helfer-einrichten.sh angelegt) startet dieses Skript, sobald dort etwas
geschrieben wird. Es prüft jeden Auftrag streng, führt ihn aus und schreibt das Ergebnis
nach infra/state/helfer.json, das die API lesen darf.

Nur die Standardbibliothek; läuft als root mit `python3 -I`.

  helfer.py              Aufträge abarbeiten und Zustand schreiben
  helfer.py --notfall    nach der Erstinstallation: Sicherungspasswort für die
                         Web-Oberfläche bereitlegen, bis es als notiert bestätigt ist
"""

from __future__ import annotations

import fcntl
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from datetime import UTC, datetime
from pathlib import Path

INFRA = Path(__file__).resolve().parent
ENV_FILE = INFRA / ".env"
STATE = INFRA / "state"
REQUESTS = STATE / "auftraege"
STATE_FILE = STATE / "helfer.json"
EMERGENCY = STATE / "notfall.json"
LOCK = INFRA / ".helfer.lock"
BACKUP_LOG = Path("/var/log/schlagkartei-backup.log")
UPDATE_LOG = Path("/var/log/schlagkartei-update.log")
CRON_BACKUP = Path("/etc/cron.d/schlagkartei")
CRON_UPDATE = Path("/etc/cron.d/schlagkartei-update")
SSH_DIR = Path("/root/.ssh")
# Benutzer im API-Container (Dockerfile.prod); darf notfall.json lesen.
API_UID = 1000
KEEP_RESULTS = 20

# Gleich wie app/setup/helper.py; hier wird ein zweites Mal geprüft.
REPOSITORY = re.compile(
    r"^(sftp:[A-Za-z0-9._@:/~+-]+|s3:https://[A-Za-z0-9._:/~+-]+|b2:[A-Za-z0-9._:/~+-]+)$"
)
CREDENTIAL = re.compile(r"^[A-Za-z0-9/+=._-]{1,200}$")
# Hetzner Storage Box: Hauptkonto u12345 oder Unterkonto u12345-sub1 (ADR-100)
STORAGE_BOX_USER = re.compile(r"^u[0-9]{3,10}(-sub[0-9]{1,4})?$")
REQUEST_NAME = re.compile(r"^[0-9a-f-]{36}\.json$")
CREDENTIAL_KEYS = {
    "aws_access_key_id": "AWS_ACCESS_KEY_ID",
    "aws_secret_access_key": "AWS_SECRET_ACCESS_KEY",
    "aws_default_region": "AWS_DEFAULT_REGION",
    "b2_account_id": "B2_ACCOUNT_ID",
    "b2_account_key": "B2_ACCOUNT_KEY",
}


class Failed(Exception):
    """Auftrag nicht ausführbar; die Meldung erscheint in der Web-Oberfläche."""


def now() -> str:
    return datetime.now(UTC).strftime("%Y-%m-%dT%H:%M:%SZ")


# --- infra/.env ---------------------------------------------------------------------------


def env_value(key: str) -> str:
    if not ENV_FILE.exists():
        return ""
    value = ""
    for line in ENV_FILE.read_text(encoding="utf-8").splitlines():
        if line.startswith(f"{key}="):
            value = line[len(key) + 1 :]
    return value


def set_env(values: dict[str, str]) -> None:
    """Ersetzt oder ergänzt Zeilen KEY=wert; Werte sind vorher geprüft (keine Zeilenumbrüche)."""
    for value in values.values():
        if "\n" in value or "\r" in value:
            raise Failed("Ungültiger Wert")
    lines = ENV_FILE.read_text(encoding="utf-8").splitlines() if ENV_FILE.exists() else []
    missing = dict(values)
    out = []
    for line in lines:
        key = line.split("=", 1)[0]
        if key in missing:
            out.append(f"{key}={missing.pop(key)}")
        else:
            out.append(line)
    out += [f"{k}={v}" for k, v in missing.items()]
    write_atomic(ENV_FILE, "\n".join(out) + "\n", mode=0o600, keep_owner=True)


def write_atomic(
    path: Path, text: str, mode: int = 0o644, gid: int | None = None, keep_owner: bool = False
) -> None:
    owner = path.stat() if keep_owner and path.exists() else None
    fd, tmp = tempfile.mkstemp(dir=path.parent, prefix=f".{path.name}.")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(text)
        os.chmod(tmp, mode)
        if owner is not None:
            os.chown(tmp, owner.st_uid, owner.st_gid)
        elif gid is not None:
            os.chown(tmp, 0, gid)
        os.replace(tmp, path)
    except BaseException:
        Path(tmp).unlink(missing_ok=True)
        raise


# --- Zustand für die Web-Oberfläche ----------------------------------------------------------


def load_results() -> dict[str, dict[str, str]]:
    try:
        raw = json.loads(STATE_FILE.read_text(encoding="utf-8"))
        results = raw.get("requests", {})
        return results if isinstance(results, dict) else {}
    except (OSError, ValueError, AttributeError):
        return {}


def public_key() -> str:
    if not env_value("RESTIC_SSH_DIR"):
        return ""
    try:
        return (SSH_DIR / "id_ed25519.pub").read_text(encoding="utf-8").strip()
    except OSError:
        return ""


def write_state(results: dict[str, dict[str, str]]) -> None:
    newest = dict(sorted(results.items())[-KEEP_RESULTS:])
    state = {
        "updated_at": now(),
        "backup": {"repository": env_value("RESTIC_REPOSITORY"), "public_key": public_key()},
        "auto_update": env_value("AUTO_UPDATE").lower().startswith(("j", "y")),
        "requests": newest,
    }
    write_atomic(STATE_FILE, json.dumps(state, ensure_ascii=False, indent=1) + "\n")


def write_emergency() -> None:
    data = {
        "restic_password": env_value("RESTIC_PASSWORD"),
        "address": env_value("PUBLIC_BASE_URL"),
        "repository": env_value("RESTIC_REPOSITORY"),
    }
    # Nur root und der API-Benutzer dürfen es lesen.
    write_atomic(EMERGENCY, json.dumps(data) + "\n", mode=0o640, gid=API_UID)


# --- Aufträge ---------------------------------------------------------------------------------


def sftp_host(repository: str) -> tuple[str, int]:
    rest = repository.removeprefix("sftp:").removeprefix("//")
    hostpart = rest.split("/", 1)[0].rstrip(":")
    hostpart = hostpart.rsplit("@", 1)[-1]
    host, _, port = hostpart.partition(":")
    return host, int(port) if port.isdigit() else 22


def prepare_sftp(repository: str) -> str:
    SSH_DIR.mkdir(mode=0o700, exist_ok=True)
    key = SSH_DIR / "id_ed25519"
    if not key.exists():
        subprocess.run(
            ["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-C", "schlagkartei-sicherung",
             "-f", str(key)],
            check=True,
        )
    host, port = sftp_host(repository)
    known = SSH_DIR / "known_hosts"
    entry = host if port == 22 else f"[{host}]:{port}"
    found = subprocess.run(
        ["ssh-keygen", "-F", entry, "-f", str(known)], capture_output=True, check=False
    )
    if found.returncode != 0:
        scan = subprocess.run(
            ["ssh-keyscan", "-p", str(port), host], capture_output=True, text=True, timeout=30,
            check=False,
        )
        if not scan.stdout.strip():
            raise Failed(f"{host} ist nicht erreichbar (Port {port}).")
        with known.open("a", encoding="utf-8") as f:
            f.write(scan.stdout)
    return str(SSH_DIR)


def ensure_backup_cron() -> None:
    if not CRON_BACKUP.exists():
        CRON_BACKUP.write_text(
            "# Nächtliche Sicherung der Schlagkartei (infra/helfer.py)\n"
            f"30 2 * * * root {INFRA}/backup.sh >> {BACKUP_LOG} 2>&1\n",
            encoding="utf-8",
        )
    BACKUP_LOG.touch(exist_ok=True)


def backup_target(params: dict[str, object]) -> str:
    repository = params.get("repository")
    if not isinstance(repository, str) or not REPOSITORY.match(repository):
        raise Failed("Ziel nicht erkannt; erlaubt sind sftp:, s3:https:// und b2:.")
    values = {"RESTIC_REPOSITORY": repository}
    for key, env_key in CREDENTIAL_KEYS.items():
        value = params.get(key)
        if value is None:
            continue
        if not isinstance(value, str) or not CREDENTIAL.match(value):
            raise Failed("Zugangsdaten enthalten ungültige Zeichen.")
        values[env_key] = value
    if repository.startswith("sftp:"):
        values["RESTIC_SSH_DIR"] = prepare_sftp(repository)
    set_env(values)
    ensure_backup_cron()
    if EMERGENCY.exists():
        write_emergency()
    if repository.startswith("sftp:"):
        return "Gespeichert. Jetzt den Schlüssel beim Ziel hinterlegen und die Probesicherung starten."
    return "Gespeichert. Jetzt die Probesicherung starten."


def backup_test(_params: dict[str, object]) -> str:
    if not env_value("RESTIC_REPOSITORY"):
        raise Failed("Noch kein Sicherungsziel eingetragen.")
    with BACKUP_LOG.open("a", encoding="utf-8") as log:
        log.write(f"{datetime.now():%F %T} Probesicherung aus der Web-Oberfläche\n")
        log.flush()
        # Ohne Wiederholungen: Das Ergebnis soll gleich in der Web-Oberfläche stehen.
        run = subprocess.run(
            [str(INFRA / "backup.sh")],
            env={**os.environ, "BACKUP_RETRY_WAITS": ""},
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            check=False,
        )
        log.write(run.stdout)
    if run.returncode != 0:
        last = [line for line in run.stdout.splitlines() if line.strip()][-5:]
        raise Failed("Die Sicherung hat nicht geklappt:\n" + "\n".join(last))
    return "Sicherung geklappt."


def auto_update(params: dict[str, object]) -> str:
    on = params.get("on")
    if not isinstance(on, bool):
        raise Failed("Ungültiger Auftrag")
    set_env({"AUTO_UPDATE": "ja" if on else "nein"})
    if on:
        CRON_UPDATE.write_text(
            "# Automatisches Update der Schlagkartei (infra/helfer.py, AUTO_UPDATE in infra/.env)\n"
            f"0 4 * * 0 root {INFRA}/update.sh >> {UPDATE_LOG} 2>&1\n",
            encoding="utf-8",
        )
        UPDATE_LOG.touch(exist_ok=True)
        return "Automatische Updates sind an (sonntags um 4 Uhr)."
    CRON_UPDATE.unlink(missing_ok=True)
    return "Automatische Updates sind aus."


def storage_box_repository(user: str) -> tuple[str, str]:
    """Ziel und Rechnername einer Hetzner Storage Box; Unterkonten liegen beim Hauptkonto."""
    host = f"{user.split('-sub', 1)[0]}.your-storagebox.de"
    return f"sftp://{user}@{host}:23//schlagkartei", host


def install_storage_box_key(user: str, host: str, password: str) -> None:
    """Hinterlegt den Sicherungsschlüssel mit dem Passwort der Box (einmalig).

    Die Box kennt dafür den Befehl install-ssh-key. Das Passwort geht nur über die
    Umgebung an ein kurzlebiges SSH_ASKPASS-Skript und wird nirgends gespeichert.
    """
    key = SSH_DIR / "id_ed25519"
    base = [
        "ssh", "-p", "23", "-i", str(key),
        "-o", f"UserKnownHostsFile={SSH_DIR / 'known_hosts'}",
        "-o", "StrictHostKeyChecking=yes", "-o", "ConnectTimeout=20",
    ]
    target = f"{user}@{host}"

    def key_works() -> bool:
        check = subprocess.run(
            [*base, "-o", "BatchMode=yes", target, "ls"],
            capture_output=True, timeout=60, check=False,
        )
        return check.returncode == 0

    if key_works():
        return
    with tempfile.TemporaryDirectory(prefix="sk-askpass-") as tmp:
        askpass = Path(tmp) / "askpass"
        askpass.write_text('#!/bin/sh\nprintf \'%s\\n\' "$SK_BOX_PASSWORD"\n', encoding="utf-8")
        askpass.chmod(0o700)
        run = subprocess.run(
            [*base, "-o", "PubkeyAuthentication=no",
             "-o", "PreferredAuthentications=password,keyboard-interactive",
             "-o", "NumberOfPasswordPrompts=1", target, "install-ssh-key"],
            input=(SSH_DIR / "id_ed25519.pub").read_text(encoding="utf-8"),
            env={"PATH": os.environ.get("PATH", "/usr/bin:/bin"), "SSH_ASKPASS": str(askpass),
                 "SSH_ASKPASS_REQUIRE": "force", "DISPLAY": ":0",
                 "SK_BOX_PASSWORD": password},
            capture_output=True, text=True, timeout=90, check=False,
        )
    if run.returncode != 0 or not key_works():
        raise Failed(
            "Anmeldung an der Storage Box hat nicht geklappt. Benutzerkennung und Passwort "
            "prüfen und im Hetzner-Kundenkonto bei der Storage Box „SSH-Unterstützung“ und "
            "„Externe Erreichbarkeit“ einschalten."
        )


def storage_box(params: dict[str, object]) -> str:
    user = params.get("user")
    password = params.get("box_password")
    if not isinstance(user, str) or not STORAGE_BOX_USER.match(user):
        raise Failed("Benutzerkennung nicht erkannt; sie sieht aus wie u12345.")
    if (
        not isinstance(password, str)
        or not 0 < len(password) <= 200
        or any(c in password for c in "\r\n\0")
    ):
        raise Failed("Passwort der Storage Box fehlt.")
    repository, host = storage_box_repository(user)
    backup_target({"repository": repository})
    install_storage_box_key(user, host, password)
    return "Storage Box verbunden. " + backup_test({})


def password_noted(_params: dict[str, object]) -> str:
    EMERGENCY.unlink(missing_ok=True)
    return "Das Sicherungspasswort wird nicht mehr angezeigt."


ACTIONS = {
    "backup_target": backup_target,
    "backup_test": backup_test,
    "storage_box": storage_box,
    "auto_update": auto_update,
    "password_noted": password_noted,
}


def process() -> None:
    results = load_results()
    while True:
        files = sorted(p for p in REQUESTS.glob("*") if p.is_file())
        todo = [p for p in files if REQUEST_NAME.match(p.name)]
        # Liegen gebliebene Zwischendateien der API entfernen
        for p in files:
            if p not in todo and time.time() - p.stat().st_mtime > 60:
                p.unlink(missing_ok=True)
        if not todo:
            break
        for path in todo:
            request_id = path.stem
            try:
                request = json.loads(path.read_text(encoding="utf-8"))
            except (OSError, ValueError):
                request = {}
            finally:
                path.unlink(missing_ok=True)
            action = ACTIONS.get(request.get("action")) if isinstance(request, dict) else None
            params = request.get("params") if isinstance(request, dict) else None
            if action is None or not isinstance(params, dict):
                results[request_id] = {"state": "failed", "message": "Unbekannter Auftrag",
                                       "at": now()}
                continue
            results[request_id] = {"state": "running", "message": "", "at": now()}
            write_state(results)
            try:
                message = action(params)
                results[request_id] = {"state": "done", "message": message, "at": now()}
            except Failed as e:
                results[request_id] = {"state": "failed", "message": str(e), "at": now()}
            except Exception as e:  # noqa: BLE001 - die Web-Oberfläche soll es erfahren
                results[request_id] = {"state": "failed", "message": f"Fehler: {e}", "at": now()}
            write_state(results)
    write_state(results)


def main() -> None:
    if os.geteuid() != 0:
        sys.exit("bitte als root starten")
    REQUESTS.mkdir(parents=True, exist_ok=True)
    with LOCK.open("w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        if "--notfall" in sys.argv[1:]:
            write_emergency()
        process()


if __name__ == "__main__":
    main()
