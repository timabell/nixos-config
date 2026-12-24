{ pkgs, ... }:

# Printing to the network/USB printers we use (HP). Bare metal only.

{
  services.printing = {
    enable = true;
    drivers = [ pkgs.hplip ];
  };

  # Cinnamon's System Settings → Printers just execs system-config-printer
  # and fails silently-ish if it's missing. The programs.* option installs
  # the GUI *and* enables its D-Bus helper service (services.system-config-
  # printer), which it needs to add/modify printers via CUPS.
  programs.system-config-printer.enable = true;

  environment.systemPackages = [
    pkgs.hplip # hp-toolbox
  ];
}
