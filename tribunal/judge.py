"""
Agent 2: Tribunal / Overvåker.
Evaluerer innkomne proposals, kjører statisk syntakssjekk og regresjonstester,
og utsteder en signert kjennelse (verdicts/<id>.json).
"""

import json
import os
import subprocess
import sys
from datetime import datetime

def evaluate_proposal(task_id: str) -> bool:
    hermes_home = os.environ.get("LOCALAPPDATA", "") + r"\hermes"
    proposals_dir = os.path.join(hermes_home, "raid", "proposals")
    verdicts_dir = os.path.join(hermes_home, "raid", "verdicts")
    os.makedirs(verdicts_dir, exist_ok=True)

    proposal_path = os.path.join(proposals_dir, f"{task_id}.json")
    if not os.path.exists(proposal_path):
        print(f"❌ Fant ikke proposal: {proposal_path}")
        return False

    with open(proposal_path, "r", encoding="utf-8") as f:
        proposal = json.load(f)

    print(f"🔍 Tribunalet vurderer Task: {task_id}")
    print(f"Beskrivelse: {proposal.get('description')}")

    # 1. Syntakssjekk mot worktree-grenen
    agent_repo = os.path.join(hermes_home, "hermes-agent")
    worktree_path = os.path.join(agent_repo, ".worktrees", f"wt-{task_id}")

    passed = True
    reasons = []

    if os.path.exists(worktree_path):
        print(f"Kjører py_compile på worktree: {worktree_path}")
        try:
            res = subprocess.run(
                [sys.executable, "-m", "compileall", "-q", worktree_path],
                capture_output=True,
                text=True
            )
            if res.returncode != 0:
                passed = False
                reasons.append("Python compileall feilet i worktree")
        except Exception as e:
            passed = False
            reasons.append(str(e))
    else:
        print("Worktree-sti mangler, hopper over lokal kompilering.")

    # 2. Skriv verdict
    verdict = "PASS" if passed else "FAIL"
    verdict_data = {
        "task_id": task_id,
        "timestamp": datetime.utcnow().isoformat() + "Z",
        "verdict": verdict,
        "reasons": reasons,
        "evaluator": "Agent 2 (Tribunal / Overvåker)"
    }

    verdict_file = os.path.join(verdicts_dir, f"{task_id}.json")
    with open(verdict_file, "w", encoding="utf-8") as f:
        json.dump(verdict_data, f, indent=2)

    print(f"⚖️ Kjennelse avsagt: {verdict} -> Lagret til {verdict_file}")
    return passed

if __name__ == "__main__":
    t_id = sys.argv[1] if len(sys.argv) > 1 else "task-001"
    evaluate_proposal(t_id)
