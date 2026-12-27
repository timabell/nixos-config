#!/bin/sh
df -h /
sudo nixos-rebuild switch --flake .#`hostname`
