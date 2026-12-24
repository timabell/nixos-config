{ pkgs, ... }:

# Support for the machine's own hardware, common to every bare-metal
# host: radios, firmware updates, input devices, power, and tools for
# inspecting the hardware. External devices like printers live in their
# own modules. Bare metal only — the dev VM has no real devices.
# Per-machine quirks (kernel modules, swap) belong in hosts/<name>.nix.

{
  # bluetooth
  hardware.bluetooth = {
    enable = true;
    settings.General.FastConnectable = true;
  };

  # firmware updates
  services.fwupd = {
    enable = true;
    # Secure Boot is off, and the firmware lacks NVRAM space for dbx updates.
    # Re-enable if Secure Boot is turned on.
    daemonSettings.DisabledPlugins = [ "uefi_dbx" ];
  };

  # logitech device manager
  hardware.logitech.wireless.enable = true;

  # power management
  services.power-profiles-daemon.enable = true;

  environment.systemPackages = with pkgs; [
    pciutils # lspci
    usbutils # lsusb
    powertop
    smartmontools
    v4l-utils
    guvcview
  ];
}
