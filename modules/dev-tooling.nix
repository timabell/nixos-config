{ pkgs, ... }:

# The development toolchain — language runtimes, compilers, package
# managers, IDEs and build tools. VM ONLY: under the fleet's
# supply-chain policy all dev work happens inside the dev VM, never on
# bare metal. Imported only by the devvm.

{
  # IDEs aren't free-licensed
  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (pkgs.lib.getName pkg) [
      "rider"
      "webstorm"
      "vscode"
    ];

  # Rider 2026.2.4 is flagged insecure (CVE-2026-111497, Brotli decoder
  # overflow in the bundled .NET runtime) in both stable and unstable, so
  # nixpkgs refuses to evaluate it. JetBrains fixed it in 2026.3; the
  # nixpkgs bump (PR #593357) isn't merged yet. Permitted until then.
  # Pinned to the exact version so this stops matching once a fixed
  # version lands - then delete it.
  # https://github.com/NixOS/nixpkgs/issues/590447
  # https://github.com/NixOS/nixpkgs/pull/593357
  nixpkgs.config.permittedInsecurePackages = [ "rider-2026.2.4" ];

  environment.systemPackages = with pkgs; [
    # build toolchain
    azure-cli
    gcc
    gnumake
    pkg-config

    # IDEs
    jetbrains.rider
    jetbrains.webstorm

    # node + npm. Per-project versions via a flake.nix + direnv inside
    # individual repos.
    nodejs_24

    # direnv + nix-direnv: per-project dev shells via flake.nix +
    # `.envrc` containing `use flake`. VM-only because auto-loading
    # repo-local config (even with `direnv allow`) is one more
    # supply-chain edge we don't want on the primary host.
    direnv
    nix-direnv

    # mise — per-project runtime version manager. Hybrid model: nix
    # provides system-level node/claude/etc., mise provides
    # exact-version-match for client repos with a .tool-versions or
    # .nvmrc. VM-only for supply-chain reasons; mise pulls upstream
    # prebuilts and we don't want those touching the host. python (for
    # mise plugins) comes from modules/python.nix.
    mise
    pipx          # isolated-venv installer for Python CLIs
    beads-tui     # `bdt` — TUI for the bd issue tracker (overlays/beads-tui.nix)

    # Anthropic's Claude Code CLI. VM-only — agents run inside the VM,
    # never on the host. Pulled from unstable via overlays/from-unstable.nix
    # so we get current releases (claude-code updates weekly).
    claude-code

    # .env password manager https://github.com/gopasspw/gopass
    gopass

    # Gas City prerequisites — https://github.com/gastownhall/gascity
    # (docs/getting-started/installation.md#prerequisites). VM-only:
    # Gas City and its agents run inside the VM. The remaining prereqs
    # are already covered — jq, git and tmux come from modules/all-hosts.nix,
    # gnumake is above, and flock ships in util-linux, which is in
    # NixOS's default system packages.
    dolt    # 1.86.2+ required; pinned to unstable via overlays/from-unstable.nix
    beads   # the `bd` CLI; unstable-only, see overlays/from-unstable.nix
    go      # source builds of Gas City (1.25+)
  ];
}
