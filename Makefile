.DEFAULT_GOAL := help

.PHONY: help
help:
	@printf '%s\n' 'make test: run the unit tests and the integration tests for the host and installed cross targets' 'make clean: remove local build outputs'

.PHONY: clean
clean:
	@for artifact in ./target ./dist; do \
	  if test -L "$$artifact" || { test -e "$$artifact" && ! test -d "$$artifact"; }; then \
	    printf 'make clean: %s must be a local build directory\n' "$$artifact" >&2; exit 1; \
	  fi; \
	done
	rm -rf -- ./target ./dist

.PHONY: test
test:
	cargo test --locked -p mold-common -p mold-elf -p mold-tests -p mold --lib --test integration
