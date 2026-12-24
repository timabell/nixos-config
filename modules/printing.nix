{ pkgs, ... }:

# Printing to the network/USB printers we use (HP). Bare metal only.

{
  services.printing = {
    enable = true;
    drivers = [ pkgs.hplip ];
  };

  environment.systemPackages = [
    pkgs.hplip # hp-toolbox
  ];
}
