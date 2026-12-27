#!/bin/sh
# Updates every flake input, so newly added inputs aren't missed.
echo "+ nix flake update"
nix flake update
git commit --include flake.lock --message "Updates - flake.lock "
