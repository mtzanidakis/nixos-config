result_dir = $(wildcard result)

# delete the result directory if it exists
.PHONY: $(result_dir)
$(result_dir):
	rm -rf -- $(result_dir)

.PHONY: all
all: upgrade

.PHONY: build
build:
	nixos-rebuild build --flake .#

.PHONY: build-debug
build-debug:
	nixos-rebuild build --show-trace --flake .#

.PHONY: diff
diff:
	nvd diff /run/current-system result

.PHONY: deploy
deploy:
	nixos-rebuild switch --flake .#

.PHONY: deploy-boot
deploy-boot:
	nixos-rebuild boot --flake .#

.PHONY: gc
gc: | $(result_dir)
	nix-collect-garbage

.PHONY: gc-old
gc-old: | $(result_dir)
	nix-collect-garbage -d

.PHONY: ls-updates
ls-updates: update build diff

.PHONY: update
update:
	NIX_CONFIG="access-tokens = github.com=$$(gh auth token)" nix flake update $(INPUTS)
	nix run .#verify-claude-code -- --host "$$(hostname)"

# check the claude-code input of every host that installs it against
# Anthropic's signed release manifest and flag packaging changes since HEAD
# (BASE=<rev> to compare with another commit); `update` checks only this host
.PHONY: verify-claude-code
verify-claude-code:
	nix run .#verify-claude-code -- $(BASE)

.PHONY: upgrade
upgrade: update deploy
