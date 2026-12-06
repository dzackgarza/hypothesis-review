
ai_review_ci_schema_version := "1"
ai_review_ci_profile := "python"
ai_review_ci_ref := "main"
ai_review_ci_release_channel := "main"
ai_review_ci_workflow_template_version := "1"
ai_review_ci_local_delegation := "global-justfile"
ai_review_ci_default_branch := "main"

[doc("List available recipes.")]
[private]
default:
    @just --list

[doc("Run commit-tier Python QC through the central implementation.")]
[private]
test-commit:
    @just -f ~/ai-review-ci/justfiles/python.just -d . test-commit

[doc("Validate outgoing Python source syntax through the central implementation.")]
[private]
test-push:
    @just -f ~/ai-review-ci/justfiles/python.just -d . test-push

[doc("Run CI acceptance QC through the central implementation.")]
[private]
test-ci:
    @just -f ~/ai-review-ci/justfiles/python.just -d . test-ci

[doc("Run the scheduled whole-tree audit (semgrep and debt scans) through the central implementation.")]
[private]
ambient:
    @just -f ~/ai-review-ci/justfiles/python.just -d . ambient

[private]
_test-session-server:
    uv run pytest -q tests/test_session_server.py

[private]
_test-session:
    uv run pytest -q tests/test_session.py tests/test_session_server.py tests/test_cli_pull.py

[private]
_lock:
    uv lock --python 3.14

[private]
_serve-session-close:
    uv run python -c 'from annotate.session_server import SESSION_CLOSE_PORT, wait_for_close; raise SystemExit(0 if wait_for_close(30, SESSION_CLOSE_PORT) else 1)'

[private]
_test-source:
    uv run pytest -q tests/test_source.py

[private]
_test-config:
    uv run pytest -q tests/test_config.py tests/test_cli_commands.py

[private]
_typecheck:
    just -f ~/ai-review-ci/justfiles/python.just -d . _mypy

[private]
proof-integrated:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "=== integrated proof: preflight ==="
    : "${ANNOTATE_HARNESS_URL:?required -- the client harness base URL served by dev-server/run-harness.mjs}"
    uv run annotate doctor
    curl -sf "${ANNOTATE_HARNESS_URL}" >/dev/null
    echo "=== integrated proof: live-boundary suite (pg opt-in) ==="
    ANNOTATE_PG_IT=1 uv run pytest -q tests/
    echo "=== integrated proof: session close over the real loopback ==="
    uv run pytest -q tests/test_session_server.py
    echo "=== integrated proof: complete ==="
    echo "Browser legs (login, annotate, Send-to-agent click, screenshots) are driven"
    echo "by the harness runner; captures land in .proof/ for the PR evidence index."

[doc("Run one test file or an exact case in that file.")]
test-file file case="":
    @ai-test-focus --runner pytest --file {{quote(file)}} {{if case == "" { "" } else { "--case " + quote(case) }}}
