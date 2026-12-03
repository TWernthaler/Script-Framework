# Script-Framework Development Guide

**For Phase 1 (Bash Framework)**  
**Last Updated:** 2026-03-31

---

## 🚀 Quick Start for New Developers

### 1. Clone & Setup
```bash
# Clone repository
git clone <repo-url> && cd Script-Framework

# Activate Git hooks (one-time after clone)
make -C Bash install-hooks

# Verify setup
make -C Bash lint && make -C Bash test
```

### 2. Optional: Enable Strict Mode
```bash
# For testing (recommended for critical changes)
STRICT_MODE=1 ./Bash/bin/update.sh --dry-run
```

### 3. Read Core Documentation
```bash
# SSOT hierarchy (read in order):
cat ReadMe.md                           # Quick Start + TISAX overview
cat Bash/ReadMe.md                      # Module inventory + env-concept
cat docs/DISTRIBUTION.md                 # Release, Verteilung, Modulregeln
```

---

## 📝 How to Add a New Bash Module

### Step 1: Plan Module Name & Function

Follow naming convention: **lib_<functionality>.sh**

Examples:
- `lib_json_log.sh` → function `lib_json_log()`
- `lib_health_check.sh` → function `lib_health_check()`

**Standalone loadable (REQUIRED for new modules):**  
A module must work when loaded alone via `sf_load <name>`. Use framework helpers such as
`lib_log_*` or `lib_is_true` only if they exist (`declare -F lib_log_warn`), never call
`lib_load_env` implicitly, never fail the caller (return 0 for non-critical errors), and
respect `DRY_RUN`. See [DISTRIBUTION.md](../DISTRIBUTION.md#modulregeln).

**Alphabetical Order (CRITICAL):**  
Modules MUST be inserted alphabetically in `Bash/lib/`. Verify sort after adding:
```bash
ls -1 Bash/lib/lib_*.sh | sort
```

### Step 2: Create Module File

**Location:** `Bash/lib/lib_<name>.sh`

**Template (Minimum):**
```bash
#!/bin/bash
# lib_<name>.sh
# Purpose: [Describe what this module does]
# TISAX Segment: [Quality Gates/Traceability/Config Security/Evidence/Deviations]
# Author: [Your Name]
# Date: YYYY-MM-DD

# lib_<name>(): [Brief description]
# Usage:   lib_<name> [args]
# Return:  0 on success, non-zero on failure
# Example: lib_<name> "value"
lib_<name>() {
    local arg="${1:-default}"
    
    if [[ -z "$arg" ]]; then
        lib_log_error "lib_<name>: Argument required"
        return 1
    fi
    
    # Implementation here
    echo "Module logic: $arg"
    
    return 0
}
```

**Best Practices:**
- [ ] Add inline comments for non-trivial logic (explain WHY, not WHAT)
- [ ] Use `${VAR:-default}` pattern for all variables
- [ ] Return 0 on success, non-zero on error
- [ ] Use `lib_log_*()` functions from lib_logging.sh (not `echo`)
- [ ] Support DRY_RUN mode if applicable (check `lib_load_env()`)

### Step 3: Create Test File

**Location:** `Bash/tests/test_<name>.sh`

**Template:**
```bash
#!/bin/bash
# tests/test_<name>.sh
# Unit tests for lib_<name>.sh

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/lib_version.sh"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/lib_<name>.sh"

# test_<name>_basic(): Test basic functionality
test_<name>_basic() {
    local result
    result=$(lib_<name> "test")
    if [[ "$result" == *"test"* ]]; then
        echo "✅ test_<name>_basic PASSED"
        return 0
    else
        echo "❌ test_<name>_basic FAILED: Got '$result'"
        return 1
    fi
}

# Run all tests
test_<name>_basic
```

**Test Naming:**
- Prefix all test functions with `test_<module>_`
- Test names should be self-documenting: `test_<name>_<scenario>`

### Step 4: Update Bash/ReadMe.md

Add row to module inventory table:
```markdown
| lib_<name>.sh | `lib_<name>()` | [Brief description] | 🏷️ TISAX Category |
```

**TISAX Category Mapping:**
- 🔐 Config Security – env loading, defaults
- 📋 Audit Trail – logging, version info
- 🔍 Monitoring – health checks, metrics
- 📌 Traceability – git versioning
- ⚙️ Utilities – helper functions

### Step 5: Local Validation

```bash
# Syntax check
make -C Bash syntax

# Linting (shellcheck + yamllint)
make -C Bash lint

# Generate tests (auto-creates missing test stubs)
make -C Bash generate-tests

# Run tests
make -C Bash test

# View version
make -C Bash version
```

### Step 6: Git Commit

```bash
# Pre-commit hook will automatically run linting + syntax
git add Bash/lib/lib_<name>.sh Bash/tests/test_<name>.sh Bash/ReadMe.md

# Commit with conventional format
git commit -m "feat(Bash): Add lib_<name> module for [functionality]

- Implements lib_<name>() function
- Used for: [explain purpose]
- TISAX Segment: [segment name]
- Tests: 1/1 passing

See ReadMe.md for module inventory."

# Pre-push hook runs: make lint && make test
git push
```

### Step 7: Release

New modules reach projects only through a release (see [DISTRIBUTION.md](../DISTRIBUTION.md#release-erstellen)):

```bash
echo "1.2.0" > VERSION            # SemVer: new module = MINOR, breaking change = MAJOR
# add a section to CHANGELOG.md, commit, push to main, wait for green CI
git tag -a v1.2.0 -m "Script-Framework 1.2.0"
git push origin v1.2.0            # release workflow publishes archive + SHA-256
make -C Bash dist REF=v1.2.0      # rebuild locally, compare SHA-256 with the release
```

---

## 🔒 TISAX Compliance Checklist

When adding/modifying code, verify:

### Traceability (Nachvollziehbarkeit) ✓
- [ ] Change added via Git commit (not manual edits)
- [ ] Commit message follows `<type>(<scope>): <subject>` format
- [ ] Can reproduce exact code state via commit+tag

### Quality Gates (QS vor Integration) ✓
- [ ] Syntax check passed: `make syntax`
- [ ] Linting passed: `make lint` (shellcheck + yamllint)
- [ ] Tests passing: `make test` (100% expected)
- [ ] Pre-commit hook didn't block push

### Configuration Security (sichere Konfiguration) ✓
- [ ] No hardcoded credentials in code
- [ ] No unencrypted `.env` files committed (checked by pre-commit hook)
- [ ] All env vars use `${VAR:-default}` pattern
- [ ] Defaults are safe (non-privileged, non-sensitive)

### Evidence (Betriebsnachweise) ✓
- [ ] Code change documented in Bash/ReadMe.md
- [ ] Git log shows commit history
- [ ] CI/CD logs available (Azure/GitHub/GitLab artifacts)
- [ ] CHANGELOG.md auto-generated on main branch

### Deviation Management (Abweichungen) ✓
- [ ] If linter disabled: Justified in code with comment
  ```bash
  # shellcheck disable=SC2086 (safe here because...)
  $command_with_vars
  ```
- [ ] Deviation logged in the private evidence repository (deviations)
- [ ] Plan to remove exception in future PR

---

## 🔍 Code Review Checklist

Before requesting review:

### Functional Correctness
- [ ] Function returns proper exit codes (0=success, non-zero=error)
- [ ] Error messages use `lib_log_error()` (goes to syslog if available)
- [ ] Handles edge cases (empty input, special chars, etc.)

### Style & Conventions
- [ ] Variable names: `snake_case`
- [ ] Boolean vars: prefix with `is_`, `has_`, `_required`
- [ ] All variables quoted: `"$var"` not `$var`
- [ ] No global state mutation without documentation

### Testing
- [ ] Unit tests cover happy path + error cases
- [ ] Test file properly sources lib_version.sh first
- [ ] Can run tests: `make -C Bash test`

### Documentation
- [ ] Module documented in Bash/ReadMe.md (table + inventory)
- [ ] Function has docstring (Purpose, Usage, Return, Example)
- [ ] Non-trivial logic has inline comments explaining WHY

---

## 🐛 Debugging Tips

### Enable Debug Output
```bash
DEBUG=1 ./Bash/bin/update.sh
```

### Run Single Test
```bash
bash Bash/tests/test_<name>.sh
```

### ShellCheck Specific Check
```bash
shellcheck -x Bash/lib/lib_<name>.sh
```

### Local Lint Without Cache
```bash
python3 -m pip install shellcheck-py yamllint
make -C Bash lint
```

### Inspect Environment Variables
```bash
source Bash/lib/lib_load_env.sh
lib_load_env "update"  # Loads .env.update or defaults
declare -p | grep ^declare
```

---

## 📚 Related Documentation

- [Bash/ReadMe.md](../../Bash/ReadMe.md) – Module inventory (SSOT)
- [DISTRIBUTION.md](../DISTRIBUTION.md) – Release process, distribution, module rules
- [CI_CD.md](./CI_CD.md) – CI/CD pipeline explanation
- Evidence (quality gates, traceability, deviations) is kept in a private repository, not in this public one

---

## ❓ Common Questions

**Q: Do I need to create lib_load_env?**  
A: No. It's already a mandatory module. Include it first in any script that needs env vars.

**Q: Can I modify an existing module?**  
A: Yes, but ensure tests still pass. If behavior changes, update docs + CHANGELOG (auto-generated).

**Q: Is `set -euo pipefail` required?**  
A: Only in critical scripts (enabled via `STRICT_MODE=1`). Standard modules use defensive practices instead.

**Q: What if a test fails in CI but passes locally?**  
A: Check OS/shell version differences. CI runs on ubuntu-latest; test locally if you develop on macOS/Windows.

**Q: How do I add a dependency?**  
A: Update Bash/lib/lib_health_check.sh to validate it exists, then document in Bash/ReadMe.md.

---

_Reviewed in consideration of the TISAX compliance framework._
