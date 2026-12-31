.DEFAULT_GOAL := help

.PHONY: help
## Show the help screen
help:
	@printf "Available targets:\n\n"
	@awk '/^[a-zA-Z\-_0-9%:\\]+/ { \
		helpMessage = match(lastLine, /^## (.*)/); \
		if (helpMessage) { \
			helpCommand = $$1; \
			helpMessage = substr(lastLine, RSTART + 3, RLENGTH); \
			gsub("\\\\", "", helpCommand); \
			gsub(":+$$", "", helpCommand); \
			printf "  \x1b[32;01m%-35s\x1b[0m %s\n", helpCommand, helpMessage; \
		} \
	} \
	{ lastLine = $$0 }' $(MAKEFILE_LIST) | sort -u
	@printf "\n"

.PHONY: check
## Lint and test the shell scripts
check: bash/lint bash/test

.PHONY: all
## Same as check
all: check

.PHONY: test
## Run all tests
test: bash/test

.PHONY: clean
## Remove npm packages installed inside the actions
clean:
	rm -rf actions/*/node_modules

.PHONY: bash/lint
## Check the shell scripts and tests with ShellCheck
bash/lint:
	shellcheck actions/*/*.sh tests/*.bats

.PHONY: bash/test
## Run the Bats tests
bash/test:
	bats tests/
