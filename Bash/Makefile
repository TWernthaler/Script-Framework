# =============================================================================
#  Makefile – Script-Framework (Bash)
#  Purpose:   Verwaltung von Versionierung, Changelog, Releases und Tests
#
#  Notes:
#    - Läuft im Verzeichnis Script-Framework/Bash/
#    - Nutzt Git für Versionierung und Changelog
#    - Führt Syntax-Checks und Modul-Tests aus
# =============================================================================

FRAMEWORK_ROOT := $(shell dirname $(realpath $(lastword $(MAKEFILE_LIST))))

.PHONY: version changelog release test syntax lint install-hooks generate-tests dist verify-version

# -----------------------------------------------------------------------------
#  Version anzeigen (aus Git-Tags)
# -----------------------------------------------------------------------------
version:
	@echo "Version: $$(git -C $(FRAMEWORK_ROOT) describe --tags --always)"

# -----------------------------------------------------------------------------
#  Changelog generieren
# -----------------------------------------------------------------------------
changelog:
	@git -C $(FRAMEWORK_ROOT) log \
		--pretty=format:"## %h - %ad%n- %s%n" \
		--date=short > $(FRAMEWORK_ROOT)/CHANGELOG.md
	@echo "CHANGELOG.md aktualisiert."

# -----------------------------------------------------------------------------
#  Release vorbereiten
# -----------------------------------------------------------------------------
release: verify-version syntax lint test
	@ROOT="$(shell git -C $(FRAMEWORK_ROOT) rev-parse --show-toplevel)"; \
	VERSION="$$(tr -d '[:space:]' < "$$ROOT/VERSION")"; \
	grep -q "^## $$VERSION " "$$ROOT/CHANGELOG.md" || { echo "CHANGELOG.md hat keinen Abschnitt für $$VERSION"; exit 1; }; \
	echo ""; \
	echo "Release $$VERSION ist vorbereitet (Prüfungen grün, CHANGELOG vorhanden). Nächste Schritte:"; \
	echo "  1. committen und auf main pushen, CI abwarten"; \
	echo "  2. git tag -a v$$VERSION -m \"Script-Framework $$VERSION\" && git push origin v$$VERSION"; \
	echo "  3. Release-Workflow prüfen, dann: make -C Bash dist REF=v$$VERSION (SHA-256 vergleichen)"; \
	echo "Details: docs/DISTRIBUTION.md"

# -----------------------------------------------------------------------------
#  Syntax-Checks für alle Skripte
# -----------------------------------------------------------------------------
syntax:
	@echo "Prüfe Bash-Syntax..."
	@bash -n $(FRAMEWORK_ROOT)/bin/*.sh
	@bash -n $(FRAMEWORK_ROOT)/lib/*.sh
	@bash -n $(FRAMEWORK_ROOT)/tests/*.sh
	@bash -n $(FRAMEWORK_ROOT)/bin/sf $(FRAMEWORK_ROOT)/sf-load.sh $(FRAMEWORK_ROOT)/bootstrap/*.sh
	@ROOT="$(shell git -C $(FRAMEWORK_ROOT) rev-parse --show-toplevel)"; \
	bash -n "$$ROOT/.githooks/pre-commit" "$$ROOT/.githooks/pre-push" "$$ROOT/.githooks/post-commit"
	@echo "Syntax-Checks OK."

# -----------------------------------------------------------------------------
#  Modul-Tests ausführen
# -----------------------------------------------------------------------------
test:
	@echo "Starte Modul-Tests..."
	@bash $(FRAMEWORK_ROOT)/tests/test-runner.sh

# -----------------------------------------------------------------------------
#  Linter – ShellCheck + yamllint (prophylaktische Qualitätsprüfung)
# -----------------------------------------------------------------------------
lint:
	@echo "Starte Linting (shellcheck + yamllint)..."
	@if command -v shellcheck >/dev/null 2>&1; then \
	  ROOT="$(shell git -C $(FRAMEWORK_ROOT) rev-parse --show-toplevel)" && \
	  shellcheck -x $(FRAMEWORK_ROOT)/lib/*.sh $(FRAMEWORK_ROOT)/bin/*.sh $(FRAMEWORK_ROOT)/tests/*.sh \
	    $(FRAMEWORK_ROOT)/bin/sf $(FRAMEWORK_ROOT)/sf-load.sh $(FRAMEWORK_ROOT)/bootstrap/*.sh && \
	  shellcheck -x "$$ROOT/.githooks/pre-commit" "$$ROOT/.githooks/pre-push" "$$ROOT/.githooks/post-commit" && \
	  echo "  shellcheck OK."; \
	else \
	  echo "  shellcheck nicht verfügbar – übersprungen."; \
	fi
	@ROOT="$(shell git -C $(FRAMEWORK_ROOT) rev-parse --show-toplevel)"; \
	if command -v yamllint >/dev/null 2>&1; then \
	  yamllint -c "$$ROOT/.yamllint.yml" \
	    $$(ls -d "$$ROOT"/azure-pipelines.yml "$$ROOT"/.gitlab-ci.yml "$$ROOT"/.github/workflows/*.yml 2>/dev/null) && \
	  echo "  yamllint OK."; \
	else \
	  echo "  yamllint nicht verfügbar – übersprungen."; \
	fi

# -----------------------------------------------------------------------------
#  Git-Hooks aus dem Repo aktivieren (teamweit reproduzierbar)
# -----------------------------------------------------------------------------
install-hooks:
	@ROOT="$(shell git -C $(FRAMEWORK_ROOT) rev-parse --show-toplevel)"; \
	git -C "$$ROOT" config core.hooksPath .githooks; \
	chmod +x "$$ROOT/.githooks/"*; \
	echo "Git-Hooks aktiviert über core.hooksPath=.githooks"

# -----------------------------------------------------------------------------
#  Tests für alle Module generieren
# -----------------------------------------------------------------------------
generate-tests:
	@echo "Erzeuge Modul-Testdateien..."
	@bash $(FRAMEWORK_ROOT)/bin/generate-all-tests.sh

# -----------------------------------------------------------------------------
#  Release-Archiv bauen (reproduzierbar aus einem Git-Stand)
#  make dist [REF=v1.2.3] -> dist/script-framework-<VERSION>.tar.gz + .sha256
#  Gleicher Commit ergibt dasselbe Archiv (git archive + gzip -n).
# -----------------------------------------------------------------------------
dist:
	@ROOT="$(shell git -C $(FRAMEWORK_ROOT) rev-parse --show-toplevel)"; \
	REF="$${REF:-HEAD}"; \
	VERSION="$$(git -C "$$ROOT" show "$$REF:VERSION" 2>/dev/null | tr -d '[:space:]')"; \
	echo "$$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$$' || { echo "Keine gültige VERSION in $$REF (committet?)"; exit 1; }; \
	NAME="script-framework-$$VERSION"; \
	mkdir -p "$$ROOT/dist" && \
	git -C "$$ROOT" archive --format=tar --prefix="$$NAME/" "$$REF" | gzip -n -9 > "$$ROOT/dist/$$NAME.tar.gz" && \
	(cd "$$ROOT/dist" && sha256sum "$$NAME.tar.gz" > "$$NAME.tar.gz.sha256") && \
	echo "Built dist/$$NAME.tar.gz" && cat "$$ROOT/dist/$$NAME.tar.gz.sha256"

# -----------------------------------------------------------------------------
#  Prüft VERSION (SemVer) und optional, dass ein Release-Tag (TAG=v1.2.3) passt
# -----------------------------------------------------------------------------
verify-version:
	@ROOT="$(shell git -C $(FRAMEWORK_ROOT) rev-parse --show-toplevel)"; \
	VERSION="$$(tr -d '[:space:]' < "$$ROOT/VERSION")"; \
	echo "$$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$$' || { echo "VERSION ist keine SemVer-Version: $$VERSION"; exit 1; }; \
	if [ -n "$${TAG:-}" ] && [ "$$TAG" != "v$$VERSION" ]; then echo "Tag $$TAG passt nicht zu VERSION $$VERSION"; exit 1; fi; \
	echo "VERSION $$VERSION ok"
