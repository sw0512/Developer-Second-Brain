#!/usr/bin/env python3
"""Adapt Codex patch events/rollouts to the existing Claude hook contract.

Only the transport changes here. Detection thresholds and proposal-order policy
remain in the two shell hooks. Rollout parsing is deliberately isolated because
Codex documents transcript_path, but does not promise a stable transcript schema.
"""

import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time


HOOKS = Path(__file__).resolve().parent


def messages(path):
    """Stream response items once; ignore duplicated event_msg UI notifications."""
    with open(path, encoding="utf-8") as stream:
        for line in stream:
            entry = json.loads(line)
            if entry.get("type") != "response_item":
                continue
            item = entry.get("payload", {})
            kind = item.get("type")
            if kind == "message" and item.get("role") in ("assistant", "user"):
                # Reasoning is not a proposal shown to the user.
                if item.get("channel") == "analysis":
                    continue
                blocks = item.get("content", [])
                if not isinstance(blocks, list):
                    raise ValueError("unknown Codex message shape")
                text = "\n".join(b.get("text", "") for b in blocks
                                 if b.get("type") in ("input_text", "output_text", "text"))
                if item["role"] == "user":
                    for tag in ("environment_context", "permissions instructions",
                                "skills_instructions", "system-reminder"):
                        text = re.sub(r"<" + tag + r">.*?</" + tag + r">", "", text,
                                      flags=re.S)
                if text.strip():
                    yield {"message": {"role": item["role"], "content": text}}
            elif kind in ("function_call", "custom_tool_call"):
                name = item.get("name", "").rsplit(".", 1)[-1]
                yield {"message": {"role": "assistant", "content": [
                    {"type": "tool_use", "name": "Edit" if name == "apply_patch" else name}
                ]}}
            elif kind in ("function_call_output", "custom_tool_call_output"):
                yield {"message": {"role": "user", "content": [{"type": "tool_result"}]}}


def patch_targets(patch, cwd):
    """Every destination matters: patches may add several files or move a file."""
    if not isinstance(patch, str) or not patch.startswith("*** Begin Patch\n"):
        raise ValueError("unknown patch shape")
    for line in patch.splitlines():
        match = re.fullmatch(r"\*\*\* (?:Add File|Update File|Delete File|Move to): (.+)", line)
        if match:
            path = Path(match[1]).expanduser()
            yield str((path if path.is_absolute() else Path(cwd) / path).resolve())


def observed_edits(event):
    """Count delivered patch events, including calls hidden inside code-mode exec.

    Keep this separate from the shared project cooldown. A rollout can contain only
    the outer exec call, so searching its text for 'apply_patch' would be unreliable.
    The hook event itself is the evidence that an actual patch call occurred.
    """
    state = Path(os.environ.get("SECOND_BRAIN_STATE_DIR",
                                str(Path.home() / ".claude/second-brain-state"))).expanduser()
    state.mkdir(parents=True, exist_ok=True)
    key = hashlib.sha256((event["cwd"] + "\0" + event["session_id"]).encode()).hexdigest()
    path = state / ("codex-" + key + ".json")
    # One shared lock avoids deleting an active per-session lock during cleanup.
    with (state / "codex.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        for old in state.glob("codex-*.json"):
            if time.time() - old.stat().st_mtime > 30 * 86400:
                old.unlink()
        data = json.loads(path.read_text()) if path.exists() else {"ids": []}
        call_id = event.get("tool_use_id")
        if not call_id:
            raise ValueError("missing patch call id")
        if call_id not in data["ids"]:
            data["ids"].append(call_id)
            path.write_text(json.dumps(data))
        return len(data["ids"])


def run(mode, event):
    if event.get("tool_name") != "apply_patch":
        return ""
    env = os.environ.copy()
    # macOS /var and /tmp are symlinks. Normalize the root with the same rule as
    # patch destinations, otherwise a real vault target looks like an outside path.
    vault = Path(env.get("SECOND_BRAIN_VAULT", str(Path.home() / "DeveloperSecondBrain"))).expanduser()
    if not vault.is_absolute():
        vault = Path(event["cwd"]) / vault
    env["SECOND_BRAIN_VAULT"] = str(vault.resolve())
    if mode == "guard" and env.get("SECOND_BRAIN_GUARD_DISABLED") == "1":
        return ""
    if mode == "detect" and env.get("SECOND_BRAIN_HOOK_DISABLED") == "1":
        return ""
    targets = []
    if mode == "guard":
        root = Path(env["SECOND_BRAIN_VAULT"])
        targets = [p for p in patch_targets(event["tool_input"]["command"], event["cwd"])
                   if root in Path(p).parents and not Path(p).exists()]
        if not targets:
            return ""  # Most edits are source files, not new vault documents.
    # Missing/invalid transcripts preserve the existing hooks' fail-open posture.
    with tempfile.TemporaryDirectory(prefix="second-brain-codex-") as scratch:
        transcript = Path(scratch) / "normalized.jsonl"
        known_edits = 0
        message_count = 0
        with transcript.open("w", encoding="utf-8") as out:
            for message in messages(event["transcript_path"]):
                content = message["message"]["content"]
                if isinstance(content, list):
                    known_edits += sum(b.get("name") == "Edit" for b in content)
                message_count += 1
                out.write(json.dumps(message, ensure_ascii=False) + "\n")
            if mode == "detect":
                edits = observed_edits(event)
                # Add hidden calls without inflating the message threshold: a separate
                # content block is folded into an existing message below.
                missing = max(0, edits - known_edits)
        if not message_count:
            return ""  # unknown transcript schema, never infer consent from it
        if mode == "detect" and missing:
            # Streaming rewrite; never slurp a multi-hundred-MB rollout.
            augmented = Path(scratch) / "augmented.jsonl"
            with transcript.open() as source, augmented.open("w") as dest:
                first = json.loads(next(source))
                content = first["message"]["content"]
                if isinstance(content, str):
                    content = [{"type": "text", "text": content}]
                content.extend({"type": "tool_use", "name": "Edit"} for _ in range(missing))
                first["message"]["content"] = content
                dest.write(json.dumps(first) + "\n")
                for line in source:
                    dest.write(line)
            transcript = augmented
        normalized = {**event, "transcript_path": str(transcript)}
        if mode == "detect":
            normalized["tool_name"] = "Edit"
            return invoke("detect-on-edit.sh", normalized, env)
        for target in targets:
            normalized.update(tool_name="Write", tool_input={"file_path": target})
            output = invoke("guard-vault-write.sh", normalized, env)
            if output:
                return output  # One unproposed new file blocks the entire patch.
    return ""


def invoke(script, event, env):
    result = subprocess.run(["bash", str(HOOKS / script)], input=json.dumps(event),
                            text=True, capture_output=True, env=env, timeout=8)
    return result.stdout if result.returncode == 0 else ""


if __name__ == "__main__":
    try:
        output = run(sys.argv[1], json.load(sys.stdin))
        if output:
            print(output, end="")
    except (OSError, ValueError, KeyError, TypeError, AttributeError, subprocess.SubprocessError):
        # Same failure posture as the existing hooks, not a security boundary.
        pass
