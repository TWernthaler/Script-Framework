# CI/CD Strategy & Pipeline Documentation

> **Hinweis (öffentliches Repository):** Hier ist nur die GitHub-Actions-Pipeline (`.github/workflows/bash-framework.yml`) enthalten. Die beschriebenen Azure- und GitLab-Varianten können bei Bedarf nach demselben Muster ergänzt werden.

**Last Updated:** 2026-03-31  
**Status:** Phase 1 (Bash) – All 3 platforms synchronized

---

## 🎯 Why 3 CI/CD Platforms?

### Platform Independence Strategy

Script-Framework does NOT mandate a single CI/CD platform because:

1. **Team Flexibility:** Developers work on different platforms
   - Azure customers may use Azure Pipelines
   - GitHub-native projects use GitHub Actions
   - GitLab instances use GitLab CI
   
2. **No Single Point of Failure:** If one platform is down, others continue
   
3. **Skill Distribution:** Different teams have different expertise
   - Azure DevOps specialist → Azure Pipelines
   - GitHub expert → GitHub Actions  
   - GitLab runner admin → GitLab CI

4. **Same Quality Standards:** All 3 enforce identical validation gates (see below)

### Decision: "Maintain All 3 with Parity"

Rather than forcing one platform, we **sync all three** to same quality standards:
- Same validation stages (Syntax → Lint → Test → Changelog)
- Same caching strategies (pip cache for shellcheck-py, yamllint)
- Same artifact policies (main branch only, 30-day retention)

---

## 📋 Unified Quality Gates (All Platforms)

Every commit passing through **any** pipeline goes through:

```
Stage 1: Syntax Check (Bash)
    ↓
Stage 2: Linting (ShellCheck + yamllint, pip-cached)
    ↓
Stage 3: Test Files Generation
    ↓
Stage 4: Test Execution (12/12 modules)
    ↓
Stage 5: Changelog Generation & Publishing (main branch only)
```

### Stage 1: Syntax Check ✅
**Purpose:** Catch basic shell syntax errors early  
**Tools:** Bash `-n` flag  
**Runs on:** All commits, all branches  
**Fails if:** Any .sh file has syntax error  

### Stage 2: Linting ✅
**Purpose:** Enforce code style + detect antipatterns  
**Tools:**
- **ShellCheck (via shellcheck-py pip package)**
  - Detects: unquoted variables, wrong operators, etc.
  - Config: `.shellcheckrc` (SC1091 disabled for dynamic sourcing)
- **yamllint (via pip)**
  - Detects: YAML malformation in .yml files
  - Config: `.yamllint.yml` (line-length: 120)

**Caching:** Pip packages cached per-platform to speed up `pip install`
- **Azure:** `Cache@2` task (key-based, 30+ day default)
- **GitHub:** `setup-python@v4` with `cache: pip`
- **GitLab:** No native caching; uses ubuntu image with `pip install`

**Runs on:** All commits, all branches  
**Fails if:** ShellCheck or yamllint violations found  

### Stage 3: Test Files Generation ✅
**Purpose:** Auto-create test stubs if missing  
**Command:** `make -C Bash generate-tests`  
**Idempotent:** Yes (safe to run multiple times)  
**Runs on:** All commits, all branches  
**Fails if:** make target fails (usually won't happen)  

### Stage 4: Test Execution ✅
**Purpose:** Verify all 12 modules work correctly  
**Command:** `make -C Bash test`  
**Coverage:** 12/12 module tests (test_*.sh per module)  
**Runs on:** All commits, all branches  
**Fails if:** Any test returns non-zero exit code  

### Stage 5: Changelog Generation & Publishing ✅
**Purpose:** Auto-generate CHANGELOG.md from Git history  
**Command:** `make -C Bash changelog`  
**Output:** Bash/CHANGELOG.md  
**Trigger:** **main branch only** (push or PR merge)  
**Artifacts:**
- **Azure:** PublishBuildArtifacts@1 task → build artifacts (30 days)
- **GitHub:** actions/upload-artifact@v3 (retention-days: 30)
- **GitLab:** artifacts.paths + expire_in: 30 days

**Purpose of Publishing:** Allows release managers to download official CHANGELOG without Git clone

---

## 🏗️ Platform-Specific Implementations

### Azure Pipelines (azure-pipelines.yml)
**Strengths:**
- ✅ Native Windows support (can add Windows agents later)
- ✅ Mature pip caching via Cache@2 task
- ✅ Strong artifact management

**Design:**
```yaml
trigger: [main]
pool: vmImage: 'ubuntu-latest'

steps:
  1. Checkout
  2. Install Dependencies (apt-get)
  3. Syntax Check
  4. Cache pip packages
  5. Lint (pip install + make lint)
  6. Generate Tests
  7. Run Tests
  8. Changelog Generation (main only)
  9. PublishBuildArtifacts (main only)
```

**Why this design:**
- Single serial pipeline (simplest for Bash-only Phase 1)
- pip cache speeds up lint (expensive: shellcheck-py takes time)
- PublishBuildArtifacts ensures CI logs preserved

---

### GitHub Actions (.github/workflows/bash-framework.yml)
**Strengths:**
- ✅ Native GitHub PR integration (shows status checks)
- ✅ Parallel job execution (can run lint + test simultaneously)
- ✅ Simple Python caching (setup-python@v4)

**Design:**
```yaml
on: [push main, pull_request main]

jobs:
  syntax:
    runs-on: ubuntu-latest
    ↓ (always runs)
  
  lint:
    runs-on: ubuntu-latest
    setup-python: cache: pip
    ↓ (parallel with test after syntax)
  
  test:
    runs-on: ubuntu-latest
    ↓ (parallel with lint after syntax)
  
  changelog:
    if: main branch push only
    ↓ (after syntax/lint/test complete)
```

**Why this design:**
- 4 separate jobs allow parallel execution (faster feedback)
- lint + test run simultaneously after syntax check
- changelog only triggers on main (not PR)
- upload-artifact with retention policy maintains history

---

### GitLab CI (.gitlab-ci.yml)
**Strengths:**
- ✅ GitLab-native runner support (can use shared runners)
- ✅ Flexible image selection (switched to ubuntu:latest for better package support)

**Design:**
```yaml
stages: [syntax, lint, test, changelog]

syntax_check:
  image: ubuntu:latest
  stage: syntax

lint_framework:
  image: ubuntu:latest
  stage: lint
  (pip install shellcheck-py yamllint)

test_framework:
  image: ubuntu:latest
  stage: test

generate_changelog:
  image: ubuntu:latest
  stage: changelog
  only: [main]
  artifacts:
    expire_in: 30 days
```

**Why this design:**
- ubuntu:latest more stable than alpine (better bash compatibility)
- Fixed FRAMEWORK_DIR to "Bash" (relative, not absolute path)
- 4-stage pipeline (sequential, clear progression)
- Artifacts with expire_in policy (30 days)

---

## 🔄 Synchronization Strategy

### "Source of Truth" for Each Pipeline
- **Logic:** Bash/Makefile (make targets are platform-independent)
- **Build Steps:** Each platform implements same sequence via native syntax
- **Quality Gates:** All 3 enforce identical validation (Syntax → Lint → Test → Changelog)

### When Updating Pipelines
If you modify **azure-pipelines.yml**, also update:
1. **.github/workflows/bash-framework.yml** – Keep stages parallel but in same order
2. **.gitlab-ci.yml** – Keep stages in same sequence

**Validation:** All three must have:
- [ ] Syntax check stage
- [ ] Lint stage (with pip cache policy)
- [ ] Test stage (with generate-tests before test)
- [ ] Changelog stage (main branch only, with artifacts)

---

## 📊 Pipeline Comparison Matrix

| Aspect | Azure | GitHub | GitLab |
|--------|-------|--------|--------|
| **Execution** | Sequential | Parallel (syntax→lint+test→changelog) | Sequential |
| **Speed** | Medium | Fast (parallel) | Medium |
| **Image** | ubuntu-latest | ubuntu-latest | ubuntu:latest |
| **Pip Cache** | Cache@2 task (key-based) | setup-python (integrated) | No native cache |
| **Branch Filter** | trigger: [main] | on.push.branches | only: [main] |
| **Artifacts** | PublishBuildArtifacts | upload-artifact | artifacts.paths |
| **Windows Support** | Ready (add pool) | Ready (add runner) | ⏳ Planned Phase 2 |

---

## 🚀 Deployment & Release Process

### Current (Phase 1 – Bash Only)
Scripts are deployed via:
1. **Git clone** + `make -C Bash install-hooks` (developer machines)
2. **CI artifact download** (CHANGELOG.md only published)
3. **Manual copy** to target hosts (no auto-deploy configured)

### Future Considerations
- **Phase 2** (PowerShell): May add automated deployment to Windows hosts
- **Artifact versioning:** Consider semantic versioning tags for releases

---

## 🔧 Maintenance & Troubleshooting

### Pipeline Failure: Linting
```bash
# Reproduce locally
make -C Bash lint

# Fix ShellCheck violations
shellcheck Bash/lib/lib_*.sh

# Fix YAML violations  
yamllint azure-pipelines.yml .gitlab-ci.yml .github/workflows/bash-framework.yml
```

### Pipeline Failure: Tests
```bash
# Run locally
make -C Bash generate-tests
make -C Bash test

# Debug single test
bash Bash/tests/test_<module>.sh
```

### Slow Linting
- If `pip install` is slow: Check pip cache expiration
- Azure: Review `cache` task restore policy
- GitHub: Check setup-python cache key consistency
- GitLab: Consider adding container registry cache layer

---

## 📈 Future Enhancements

### Phase 2 (PowerShell)
- [ ] Add Windows agent to Azure Pipelines
- [ ] Add Windows runner to GitHub Actions
- [ ] Add PowerShell linting (PSScriptAnalyzer)
- [ ] Extend CI/CD to PowerShell/ directory

### Code Coverage
- [ ] Add coverage metrics (bash-cov or bats-based)
- [ ] Set minimum coverage threshold

### Parallel Testing
- [ ] Split 12 tests across multiple agents for faster feedback
- [ ] Only for platforms that support it (GitHub already does)

---

## 📚 Related Documentation

- [azure-pipelines.yml](../../azure-pipelines.yml) – Azure implementation
- [.gitlab-ci.yml](../../.gitlab-ci.yml) – GitLab implementation
- [.github/workflows/bash-framework.yml](../../.github/workflows/bash-framework.yml) – GitHub implementation
- [Bash/Makefile](../../Bash/Makefile) – Core build targets (platform-independent)
- [PROJECT_STATUS.md](./PROJECT_STATUS.md) – Roadmap + Phase priorities
- [DEVELOPMENT_GUIDE.md](./DEVELOPMENT_GUIDE.md) – How to work with the framework

---

_Reviewed in consideration of the multi-platform strategy._

---

## Bekannte Einschränkung: SHA-256-Repository und `actions/checkout`

Dieses Repository verwendet das Git-Objektformat **SHA-256** (nicht zu verwechseln mit
Commit-Signaturen). `actions/checkout` legt lokal ein SHA-1-Repository an und scheitert
daran mit `fatal: mismatched algorithms: client sha1; server sha256` (nachgewiesen mit
v4.2.2, Stand 2026-12-03).

- **Umgehung:** Alle Workflows nutzen einen eigenen Schritt
  `Checkout Repository (SHA-256)` (`git init --object-format=sha256`, Fetch des
  auslösenden Commits). Das Repository ist öffentlich, ein Token ist dafür nicht nötig.
- **Überwachung:** `.github/workflows/probe-checkout-sha256.yml` prüft monatlich und manuell
  die aktuelle Hauptversion von `actions/checkout`. Klappt der Checkout, legt der Workflow
  ein Issue an; ebenso, wenn eine neue Hauptversion erscheint und der Prüf-Workflow
  angehoben werden muss.
- **Wenn unterstützt:** eigene Checkout-Schritte durch `actions/checkout` ersetzen
  (auf Commit-SHA gepinnt) und diesen Abschnitt aktualisieren.
- **Lokal:** Zum Klonen ist Git ≥ 2.29 nötig. Verteilt wird das Framework über
  Release-Archive, Hosts brauchen dafür kein Git.
