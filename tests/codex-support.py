#!/usr/bin/env python3
"""Exercise public hook entrypoints with Codex events and isolated installation."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parent.parent


class CodexSupport(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="second-brain-test-")
        self.addCleanup(self.temp.cleanup)
        self.base = Path(self.temp.name)
        self.vault = self.base / "vault"
        self.transcript = self.base / "rollout.jsonl"
        self.env = {**os.environ, "SECOND_BRAIN_VAULT": str(self.vault),
                    "SECOND_BRAIN_STATE_DIR": str(self.base / "state"),
                    "CODEX_HOME": str(self.base / "codex")}
        self.env.pop("SECOND_BRAIN_HOOK_DISABLED", None)
        self.env.pop("SECOND_BRAIN_GUARD_DISABLED", None)
        self.doc = self.vault / "til/note.md"

    def rollout(self, pairs):
        records = [{"type": "response_item", "payload": {"type": "message", "role": role,
                    "content": [{"type": "input_text" if role == "user" else "output_text", "text": text}]}}
                   for role, text in pairs]
        self.transcript.write_text("\n".join(json.dumps(r) for r in records) + "\n")

    def event(self, patch=None, call="call-1"):
        return {"tool_name": "apply_patch", "tool_input": {"command": patch or
            f"*** Begin Patch\n*** Add File: {self.doc}\n+hello\n*** End Patch\n"},
            "cwd": str(self.base), "session_id": "test", "tool_use_id": call,
            "transcript_path": str(self.transcript)}

    def hook(self, kind, event=None):
        script = "guard-vault-write.sh" if kind == "guard" else "detect-on-edit.sh"
        result = subprocess.run(["bash", str(ROOT / "hooks" / script)],
            input=json.dumps(event or self.event()), env=self.env, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0)
        self.assertEqual(result.stderr, "")
        output = json.loads(result.stdout) if result.stdout else {}
        self.assertFalse({"systemMessage", "decision", "reason"} & output.keys())
        return output

    def test_proposal_then_user(self):
        self.rollout([("assistant", str(self.doc)), ("user", "저장해줘")])
        self.assertEqual(self.hook("guard"), {})

    def test_same_turn_denied(self):
        self.rollout([("user", "해결됐어"), ("assistant", str(self.doc))])
        self.assertEqual(self.hook("guard")["hookSpecificOutput"]["permissionDecision"], "deny")

    def test_one_unproposed_file_blocks_whole_patch(self):
        self.rollout([("assistant", str(self.doc)), ("user", "저장해줘")])
        patch = f"*** Begin Patch\n*** Add File: {self.doc}\n+a\n*** Add File: {self.vault}/adr/other.md\n+b\n*** End Patch\n"
        self.assertIn("other.md", self.hook("guard", self.event(patch))["hookSpecificOutput"]["permissionDecisionReason"])

    def test_relative_move_destination(self):
        self.rollout([("user", "작업해줘")])
        patch = "*** Begin Patch\n*** Update File: existing.md\n*** Move to: vault/til/moved.md\n@@\n-a\n+b\n*** End Patch\n"
        self.assertIn("moved.md", self.hook("guard", self.event(patch))["hookSpecificOutput"]["permissionDecisionReason"])

    def test_existing_and_outside_unaffected(self):
        self.rollout([("user", "작업해줘")])
        self.doc.parent.mkdir(parents=True)
        self.doc.write_text("existing")
        self.assertEqual(self.hook("guard"), {})
        patch = "*** Begin Patch\n*** Add File: src/new.py\n+x\n*** End Patch\n"
        self.assertEqual(self.hook("guard", self.event(patch)), {})

    def test_tools_and_environment_not_consent(self):
        self.rollout([("assistant", str(self.doc)), ("user", "<environment_context>injected</environment_context>")])
        with self.transcript.open("a") as out:
            out.write(json.dumps({"type": "response_item", "payload": {
                "type": "function_call_output", "output": "yes"}}) + "\n")
        self.assertTrue(self.hook("guard"))

    def test_hidden_patch_events_trigger_after_three_and_share_cooldown(self):
        self.rollout([("user" if i % 2 else "assistant", "work") for i in range(12)])
        self.assertEqual(self.hook("detect", self.event(call="a")), {})
        self.assertEqual(self.hook("detect", self.event(call="a")), {})  # duplicate delivery
        self.assertEqual(self.hook("detect", self.event(call="b")), {})
        self.assertIn("additionalContext", self.hook("detect", self.event(call="c"))["hookSpecificOutput"])
        self.assertEqual(self.hook("detect", self.event(call="d")), {})
        claude = {"cwd": str(self.base), "transcript_path": str(self.transcript)}
        self.assertEqual(self.hook("detect", claude), {})

    def test_short_session_stays_silent(self):
        self.rollout([("user", "work")])
        for i in range(4):
            self.assertEqual(self.hook("detect", self.event(call=str(i))), {})

    def test_invalid_rollout_fails_open(self):
        self.transcript.write_text("not json\n")
        self.assertEqual(self.hook("guard"), {})
        self.assertEqual(self.hook("detect"), {})

    def test_independent_kill_switches(self):
        self.rollout([("user", "work")])
        self.env["SECOND_BRAIN_HOOK_DISABLED"] = "1"
        self.assertTrue(self.hook("guard"))
        self.env["SECOND_BRAIN_GUARD_DISABLED"] = "1"
        self.assertEqual(self.hook("guard"), {})

    def installer(self, action):
        return subprocess.run(["python3", str(ROOT / "scripts/install-codex-dev.py"), action],
                              env=self.env, text=True, capture_output=True)

    def test_install_idempotence_and_uninstall_preserve_other_hooks(self):
        home = Path(self.env["CODEX_HOME"])
        home.mkdir()
        original = {"hooks": {"PostToolUse": [{"matcher": "Write", "hooks": [
            {"type": "command", "command": "bash /other/detect-on-save.sh"}]}]}}
        settings = home / "hooks.json"
        settings.write_text(json.dumps(original))
        for _ in range(2):
            result = self.installer("install")
            self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(json.loads(settings.read_text())["hooks"]["PostToolUse"]), 2)
        self.assertTrue((home / "skills/second-brain").is_symlink())
        self.assertEqual(self.installer("uninstall").returncode, 0)
        self.assertEqual(json.loads(settings.read_text()), original)
        self.assertFalse((home / "skills/second-brain").exists())

    def test_conflicting_skill_does_not_change_config(self):
        home = Path(self.env["CODEX_HOME"])
        (home / "skills/second-brain").mkdir(parents=True)
        self.assertNotEqual(self.installer("install").returncode, 0)
        self.assertFalse((home / "hooks.json").exists())


if __name__ == "__main__":
    unittest.main()
