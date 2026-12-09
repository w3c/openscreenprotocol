BIKESHED ?= bikeshed
BIKESHED_ARGS ?= --print=plain

# Python interpreter used to create the virtual environment, the location of
# the virtual environment used to run the Python steps of the build, and the
# Python packages installed into it.
PYTHON ?= python3
VENV ?= .venv
VENV_PYTHON = $(VENV)/bin/python
VENV_STAMP = $(VENV)/.deps-installed
# Pygments is pinned: application_messages.html is committed, and its output
# changes between Pygments releases.
PYTHON_DEPS ?= Pygments==2.21.0

# Define all spec source files
BS_SOURCES = application.bs

.PHONY: lint watch all venv clean-venv check-cddl

all: application.html

# Create the virtual environment if needed, and (re)install the Python
# dependencies whenever this Makefile changes.
venv: $(VENV_STAMP)

$(VENV_STAMP): Makefile
	$(PYTHON) -m venv $(VENV)
	$(VENV_PYTHON) -m pip install --quiet --upgrade pip $(PYTHON_DEPS)
	touch $@

clean-venv:
	rm -rf $(VENV)

application.html: application.bs application_messages.html
	$(BIKESHED) $(BIKESHED_ARGS) spec $<

CDDL_SOURCES = application_messages.cddl
CDDL_OUTPUTS = application_messages.html
PYGMENTIZE_DIR = ./scripts/pygmentize_dir.py
MESSAGE_SCRIPTS = $(PYGMENTIZE_DIR) scripts/cddl_lexer.py scripts/openscreen_cddl_dfns.py

$(CDDL_OUTPUTS) : $(CDDL_SOURCES) $(MESSAGE_SCRIPTS) $(VENV_STAMP)
	$(VENV_PYTHON) $(PYGMENTIZE_DIR)

# Regenerate the committed CDDL outputs unconditionally (file timestamps are
# meaningless after a fresh checkout) and fail if they differ from git.
check-cddl: $(VENV_STAMP)
	$(VENV_PYTHON) $(PYGMENTIZE_DIR)
	git diff --exit-code -- $(CDDL_OUTPUTS) || \
		(echo "$(CDDL_OUTPUTS) is out of date: run make and commit it." && false)

lint: $(BS_SOURCES)
	@for file in $(BS_SOURCES); do \
		echo "Linting $$file..."; \
		$(BIKESHED) $(BIKESHED_ARGS) --dry-run --die-when=late --line-numbers spec $$file; \
	done

watch: $(BS_SOURCES)
	@for file in $(BS_SOURCES); do \
		echo "Browse to file://${PWD}/$$file"; \
		( $(BIKESHED) $(BIKESHED_ARGS) watch $$file & ) \
	done
