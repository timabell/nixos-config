{ pkgs, ... }:

# Tooling wanted on every nix machine — bare metal and the dev VM alike.
# This is the "safe enough for anywhere" surface: shell tooling plus a
# handful of self-contained utilities. Language build
# toolchains and package managers deliberately live in dev-tooling.nix
# (VM only), never here.

{
  environment.systemPackages = with pkgs; [
    asciinema
    btop
    bruno
    bubblewrap
    chromium
    curl
    delta
    disk-hog-backup
    dos2unix
    dig
    emote
    fastfetch
    file
    fzf
    gh
    ghostty
    git-cliff
    gitFull
    gitopolis
    gitui
    hashdeep
    htop
    inetutils
    iotop
    jq
    kdiff3
    lazydocker
    neovim
    openssl
    paths2html    # overlays/paths2html.nix
    pavucontrol
    pv
    ripgrep
    schema-explorer
    silver-searcher
    loccount
    lychee
    markdownlint-cli2
    md5-tools     # `md5-diff` etc. (overlays/md5-tools.nix)
    meld
    nethogs
    sqlite
    sqlitebrowser
    tig
    tmux
    tree
    vscode
    viddy
    vim
    wget
    xclip
    zellij
    zeal
    zola
    zsh
  ];

  # On-access scanning of /home with auto-updated definitions.
  # The module also installs the clamav package.
  services.clamav = {
    daemon.enable = true;
    daemon.settings = {
      OnAccessIncludePath = "/home";
      OnAccessExcludeUname = "clamav";
    };
    clamonacc.enable = true;
    updater.enable = true;
  };

  programs.firefox = {
    enable = true;
    # Native window title bar instead of tabs drawn in it.
    preferences."browser.tabs.inTitlebar" = 0;
  };
}
