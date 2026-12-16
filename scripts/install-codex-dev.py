#!/usr/bin/env python3
"""Install/remove the shared skill AND both hooks for local Codex development."""

import argparse
import json
import os
from pathlib import Path
import shlex
import shutil
import tempfile


ROOT = Path(__file__).resolve().parent.parent


def install(action, home):
    skill = home / "skills/second-brain"
    source = ROOT / "skills/second-brain"
    settings = home / "hooks.json"
    commands = {event: "bash " + shlex.quote(str(ROOT / "hooks" / script)) for event, script in (
        ("PostToolUse", "detect-on-edit.sh"), ("PreToolUse", "guard-vault-write.sh"))}
    data = json.loads(settings.read_text()) if settings.exists() else {}
    if not isinstance(data, dict) or not isinstance(data.get("hooks", {}), dict):
        raise ValueError("hooks.json must contain a hooks object")
    if skill.is_symlink():
        if skill.resolve() != source.resolve():
            raise ValueError("second-brain is linked to another source; leaving it untouched")
    elif skill.exists():
        raise ValueError("second-brain already exists; leaving it untouched")
    hooks = data.setdefault("hooks", {})
    for event, command in commands.items():
        entries = hooks.get(event, [])
        if not isinstance(entries, list):
            raise ValueError("hook event must be a list")
        kept = []
        for entry in entries:
            # Exact command ownership; never remove another plugin by a filename prefix.
            handlers = entry.get("hooks", [])
            remaining = [h for h in handlers if h.get("command") != command]
            if remaining or not handlers:
                kept.append({**entry, "hooks": remaining})
        if action == "install":
            kept.append({"matcher": "^apply_patch$", "hooks": [
                {"type": "command", "command": command, "timeout": 10}
            ]})
        if kept:
            hooks[event] = kept
        else:
            hooks.pop(event, None)
    if not hooks:
        data.pop("hooks", None)
    if action == "install":
        for executable in ("bash", "jq", "python3"):
            if not shutil.which(executable):
                raise ValueError("required executable missing: " + executable)
        skill.parent.mkdir(parents=True, exist_ok=True)
    if settings.exists() or action == "install":
        home.mkdir(parents=True, exist_ok=True)
        if settings.exists():
            shutil.copy2(settings, settings.with_suffix(".json.bak"))
        with tempfile.NamedTemporaryFile(mode="w", dir=home, delete=False) as out:
            temporary = Path(out.name)
            json.dump(data, out, ensure_ascii=False, indent=2)
            out.write("\n")
        try:
            temporary.replace(settings)
        finally:
            temporary.unlink(missing_ok=True)
    if action == "install":
        if not skill.is_symlink():
            skill.symlink_to(source, target_is_directory=True)
    elif skill.is_symlink():
        skill.unlink()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("install", "uninstall"))
    args = parser.parse_args()
    try:
        install(args.action, Path(os.environ.get("CODEX_HOME", "~/.codex")).expanduser())
    except (OSError, ValueError, TypeError, AttributeError) as error:
        parser.exit(1, str(error) + "\n")
    if args.action == "install":
        print("Installed second-brain and both hooks. Open a new Codex session and review /hooks.")
    else:
        print("Removed this checkout's Codex skill link and hooks.")
