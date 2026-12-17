{ pkgs, lib, ... }:

# Full devvm config — XFCE + IDEs. Layered on top of devvm-base. Applied
# via `nixos-rebuild switch --flake .#devvm` from inside a running
# devvm-base VM (fast: fetches from cache.nixos.org) rather than via a
# fresh image build (slow: cptofs).
#
# Host-side concerns (e.g. virtiofs shared folders) are deliberately left
# out — mount them ad-hoc inside the VM with `sudo mount -t virtiofs
# <tag> <mountpoint>` when you want one. Keeps this config portable
# across "with/without share" and different share tags.

{
  imports = [
    ./devvm-base.nix
  ];

  # Override the image baseName for full-image rebuilds (rare path).
  image.baseName = lib.mkForce "devvm";

  users.users.tim.shell = pkgs.zsh;
  users.users.tim.extraGroups = [ "networkmanager" "audio" "video" "docker" ];

  # XFCE desktop (lightweight alternative to Cinnamon)
  services.xserver.enable = true;
  services.xserver.displayManager.lightdm.enable = true;
  services.xserver.desktopManager.xfce.enable = true;
  services.xserver.desktopManager.xfce.enableScreensaver = false;
  services.displayManager.defaultSession = "xfce";
  services.xserver.xkb.layout = "gb";

  # No screen blanking, no DPMS standby/suspend/off — this is a VM, the
  # host already handles screen lock for the human.
  services.xserver.serverFlagsSection = ''
    Option "BlankTime" "0"
    Option "StandbyTime" "0"
    Option "SuspendTime" "0"
    Option "OffTime" "0"
  '';

  # SPICE: bidirectional clipboard + display auto-resize
  services.spice-vdagentd.enable = true;

  # spice-vdagent hardcodes a search for /dev/dri/card0; under UEFI the
  # qxl/virtio-gpu DRM device often shows up as card1, breaking both
  # clipboard and auto-resize. Symlink whichever virtio/QXL DRM card we
  # have to dri/card0.
  services.udev.extraRules = ''
    SUBSYSTEM=="drm", ATTRS{vendor}=="0x1af4", ATTRS{device}=="0x1050", SYMLINK+="dri/card0"
    SUBSYSTEM=="drm", ATTRS{vendor}=="0x1b36", ATTRS{device}=="0x0100", SYMLINK+="dri/card0"
  '';

  # FHS shim for prebuilt binaries (mise-installed node, .NET, Bun, etc.)
  # Without this, prebuilt linux-x64 binaries can't find their dynamic
  # linker (/lib64/ld-linux-x86-64.so.2 doesn't exist on NixOS) and
  # either fail or fall back to source builds.
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib   # libstdc++ — modern node, .NET, anything C++
    zlib               # very commonly linked
    openssl            # node's native modules, .NET, etc.
    icu                # node's intl support
    libxml2
    libuuid
    glib
    nss
    nspr
    atk
    at-spi2-atk
    at-spi2-core
    cups
    dbus
    expat
    libdrm
    libgbm
    libxkbcommon
    mesa
    pango
    cairo
    gdk-pixbuf
    gtk3
    alsa-lib
    freetype
    fontconfig
    libx11
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxrandr
    libxrender
    libxscrnsaver
    libxtst
    libxcb
    libxshmfence
  ];

  # Public CA bundle for system clients (curl, mise's dotnet-install.sh,
  # etc). Must be set explicitly because SSL_CERT_DIR below overrides
  # OpenSSL's compiled-in default search path at runtime, leaving clients
  # that rely on the compiled OPENSSLDIR (system curl in particular) with
  # no view of the public CAs.
  environment.sessionVariables.SSL_CERT_FILE = "/etc/ssl/certs/ca-certificates.crt";

  # Wire up trust for the ASP.NET HTTPS dev cert. The user runs
  # `dotnet dev-certs https --trust` themselves (dotnet is mise-managed,
  # not in nix, so it isn't on PATH at activation time) which on Linux
  # drops the cert into ~/.aspnet/dev-certs/trust/ as an OpenSSL hashed
  # CA dir. SSL_CERT_DIR points .NET's bundled libssl at that dir.
  #
  # Second path is ${pkgs.openssl}/etc/ssl/certs — *not* /etc/ssl/certs.
  # .NET on NixOS dlopens libssl from a nix-store openssl (the one
  # nix-ld provides to mise's dotnet) whose compiled-in OPENSSLDIR is
  # its own /nix/store/...-openssl-*/etc/ssl/certs. dev-certs --check
  # honours SSL_CERT_DIR but only resolves entries that line up with
  # that bundled OpenSSL's view of the world and produces a false
  # `[76] not trusted by OpenSSL` otherwise. Using ${pkgs.openssl}
  # resolves at build time to the exact path .NET expects.
  environment.sessionVariables.SSL_CERT_DIR =
    "$HOME/.aspnet/dev-certs/trust:${pkgs.openssl}/etc/ssl/certs";

  # 8 GiB swapfile. The qcow2 ships swapless; npm installs of big
  # dep trees can blow past 16 GiB RAM and trigger OOM-kills, taking
  # the X session with them. Place at root since /swap doesn't exist
  # on the image's flat ext4 layout (unlike x15 which has a btrfs
  # subvolume).
  swapDevices = [{
    device = "/swapfile";
    size = 8192;
  }];

  # sound
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  programs.zsh.enable = true;

  # GnuPG: needed by mise (upstream signature verification) and by gopass
  # (decrypts the password store with the user's private key). The
  # programs.gnupg.agent option installs gnupg, sets up gpg-agent as a
  # user service, and wires in a pinentry — without one, decryption
  # fails with "No pinentry". pinentry-curses keeps things terminal-only
  # so gopass works the same over SSH and inside an XFCE terminal.
  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-curses;
  };

  # NetworkManager replaces the base's plain DHCP for desktop UX.
  networking.networkmanager.enable = true;
  networking.useDHCP = lib.mkForce false;
  networking.firewall.enable = true;

  # mosh in from the host; also opens its UDP ports in the firewall.
  programs.mosh.enable = true;

  # RDP desktop for working away from the VM host, e.g. browsing dev
  # servers on localhost without forwarding each port. SPICE (the local
  # console) suffers on high-latency links; RDP copes much better.
  # The port stays shut in the firewall: the only way in is an SSH
  # tunnel through the VM host (`ssh -L 3389:localhost:3389 devvm`, see
  # devvm/README.md), so the VM never joins the tailnet and nothing new
  # is exposed beyond sshd. xrdp starts its own XFCE session rather
  # than attaching to the console's, so log out of the console first.
  services.xrdp = {
    enable = true;
    defaultWindowManager = "xfce4-session";
    openFirewall = false;
    # The NixOS module sends xrdp's and sesman's logs to /dev/null with
    # syslog off, leaving failed connections undiagnosable. Route them to
    # the journal: `journalctl -t xrdp -t xrdp-sesman`.
    extraConfDirCommands = ''
      substituteInPlace $out/xrdp.ini $out/sesman.ini \
        --replace-fail "EnableSyslog=false" "EnableSyslog=true"
    '';
  };

  # fonts
  fonts.packages = with pkgs; [ jetbrains-mono ];

  # The development toolchain (IDEs, node, mise, Gas City prereqs, etc.)
  # lives in modules/dev-tooling.nix — imported by the devvm only. This
  # host file keeps just the VM's own desktop apps and cert plumbing.
  environment.systemPackages = with pkgs; [
    # desktop conveniences
    orca

    # certutil, used by `dotnet dev-certs https --trust` to register
    # the dev cert in the Firefox/Chromium NSS databases. Without it
    # the trust step reports "only partially trusted" and
    # `dotnet dev-certs --check` returns non-zero even though OpenSSL
    # trust (the path .NET API↔API HTTPS uses, via SSL_CERT_DIR above)
    # is fine. Pulled from nssTools — the small split package — to
    # avoid dragging in the full nss library set.
    nssTools
  ];
}
