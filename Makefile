.DEFAULT_GOAL := help

# Lists every target that carries a `## ` description, in the order they appear.
# Targets without one stay out of the listing, which is how the `_` ones hide.
.PHONY: help
help:  ## Print this help
	@awk 'BEGIN{FS=":.*##"} /^[a-zA-Z0-9_\/-]+:.*##/ {printf "  %-20s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

.PHONY: deps
deps:
	sosh fetch src/wenv

.PHONY: gen
# sosh pack writes the bundle without the executable bit, and the bundle in
# gen/ is meant to be run directly.
gen: deps  ## Pack the scripts into gen/
	sosh pack -i src/wenv -o gen/wenv
	chmod +x gen/wenv
