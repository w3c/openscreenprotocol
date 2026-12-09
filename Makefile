BIKESHED ?= bikeshed
BIKESHED_ARGS ?= --print=plain

# Python interpreter used to create the virtual environment, the location of
# the virtual environment used to run the Python steps of the build, and the
# Python packages installed into it.
PYTHON ?= python3
VENV ?= .venv
VENV_PYTHON = $(VENV)/bin/python
VENV_STAMP = $(VENV)/.deps-installed
PYTHON_DEPS ?= Pygments

# Define all spec source files
BS_SOURCES = index.bs application.bs network.bs

.PHONY: lint watch all venv clean-venv

all: index.html application.html network.html

# Create the virtual environment if needed, and (re)install the Python
# dependencies whenever this Makefile changes.
venv: $(VENV_STAMP)

$(VENV_STAMP): Makefile
	$(PYTHON) -m venv $(VENV)
	$(VENV_PYTHON) -m pip install --quiet --upgrade pip $(PYTHON_DEPS)
	touch $@

clean-venv:
	rm -rf $(VENV)

index.html: index.bs messages_appendix.html
	$(BIKESHED) $(BIKESHED_ARGS) spec $<

application.html: application.bs application_messages.html
	$(BIKESHED) $(BIKESHED_ARGS) spec $<

network.html: network.bs network_messages.html
	$(BIKESHED) $(BIKESHED_ARGS) spec $<

CDDL_SOURCES = messages_appendix.cddl application_messages.cddl network_messages.cddl
CDDL_OUTPUTS = messages_appendix.html application_messages.html network_messages.html
PYGMENTIZE_DIR = ./scripts/pygmentize_dir.py
MESSAGE_SCRIPTS = $(PYGMENTIZE_DIR) scripts/cddl_lexer.py scripts/openscreen_cddl_dfns.py

$(CDDL_OUTPUTS) : $(CDDL_SOURCES) $(MESSAGE_SCRIPTS) $(VENV_STAMP)
	$(VENV_PYTHON) $(PYGMENTIZE_DIR)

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
