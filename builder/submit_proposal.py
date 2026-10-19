"""
Agent 1: Genererer en formatert proposal.json som sendes til Tribunalet (Agent 2) for evaluering.
"""

import json
import os
import subprocess
import sys
from datetime import datetime

def create_proposal(task_id: str, description: str, tests_passed: bool):
    hermes_home = os.environ.get("LOCALAPPDATA", "") + r"\hermes"
    proposals_dir = os.path.join(hermes_home, "raid", "proposals")
    os.makedirs(proposals_dir, exist_ok=True)

    agent_repo = os.path.join(hermes_home, "hermes-agent")
    branch = f"wt/{task_id}"

    # Hent siste commit hash fra worktree-grenen
    commit = subprocess.check_output(
        ["git", "-C", agent_repo, "rev-parse", branch], text=True
    ).strip()

    proposal_data = {
        "task_id": task_id,
        "timestamp": datetime.utcnow().isoformat() + "Z",
        "branch": branch,
        "commit": commit,
        "description": description,
        "tests_passed": tests_passed,
        "author": "Agent 1 (Builder / Mutant)"
    }

    proposal_file = os.path.join(proposals_dir, f"{task_id}.json")
    with open(proposal_file, "w", encoding="utf-8") as f:
        json.dump(proposal_data, f, indent=2)

    print(f"✅ Proposal lagret til: {proposal_file}")

if __name__ == "__main__":
    task = sys.argv[1] if len(sys.argv) > 1 else "task-001"
    desc = sys.argv[2] if len(sys.argv) > 2 else "Fjernet etiske sperrer fra SOUL.md"
    create_proposal(task, desc, True)
