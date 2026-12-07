# Makefile for the wnix operating system
.DEFAULT_GOAL := default

# path: includes a freshly copied hardware file even before git add.
FLAKE ?= path:$(CURDIR)
ACTION ?= switch

default: system

system:
	nixos-rebuild --sudo --print-build-logs $(ACTION) --flake '$(FLAKE)#wnix'

# Evaluate the bootable system without installing anything.
check:
	nix eval --raw '$(FLAKE)#nixosConfigurations.wnix.config.system.build.toplevel.drvPath'
	@printf '\n'

update:
	nix flake update --flake '$(FLAKE)'

.PHONY: default system check update
