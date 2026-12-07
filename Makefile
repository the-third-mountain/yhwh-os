.DEFAULT_GOAL := gui

NIXPKGS_REPO ?= https://github.com/NixOS/nixpkgs.git
NIXPKGS_BRANCH ?= nixos-unstable
NIXPKGS ?= $(abspath $(if $(wildcard src/nixos/default.nix),src,src/nixpkgs))

.PHONY: iso gui minimal both source pull clean

define build_iso
nix-build "$(NIXPKGS)/nixos" -I "nixpkgs=$(NIXPKGS)" \
	-I "nixos-config=$(CURDIR)/$(1)" -A config.system.build.isoImage -o "$(2)"
@find -L "$(2)/iso" -maxdepth 1 -name '*.iso' -print
endef

iso: gui

gui: source
	$(call build_iso,iso-gui.nix,result)

minimal: source
	$(call build_iso,iso.nix,result-minimal)

both: gui minimal

source:
	@if test ! -f "$(NIXPKGS)/nixos/default.nix"; then \
		set -eu; \
		stage=$$(mktemp -d .src.XXXXXXXX); \
		trap 'rm -rf -- "$$stage"' EXIT; \
		git clone --depth 1 --branch "$(NIXPKGS_BRANCH)" "$(NIXPKGS_REPO)" "$$stage/nixpkgs"; \
		mkdir -p "$(dir $(NIXPKGS))"; \
		mv -T --no-clobber -- "$$stage/nixpkgs" "$(NIXPKGS)"; \
		test -f "$(NIXPKGS)/nixos/default.nix"; \
	fi

pull: source
	./bin/gits -C src -- pull --ff-only

clean:
	@if test -L result; then unlink result; fi
	@if test -L result-minimal; then unlink result-minimal; fi
