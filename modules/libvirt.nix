{ lib, pkgs, ... }:

# Host side of the dev VM (devvm/README.md). Bare metal only.

{
  virtualisation.libvirtd = {
    enable = true;
    # devvm/define.sh attaches a virtiofs share; libvirt rejects qemu's old bundled virtiofsd.
    qemu.vhostUserPackages = [ pkgs.virtiofsd ];
    # Resolve VM names (libvirt domain name) to their DHCP lease, so
    # `ssh devvm` works without looking up the IP.
    nss.enableGuest = true;
  };
  programs.virt-manager.enable = true;

  # Only qemu is used. The module puts cloud-hypervisor on virtchd's path
  # regardless, and nixpkgs has flagged it insecure. mkForce replaces the
  # module's path definition outright instead of merging with it, so
  # pkgs.cloud-hypervisor is never evaluated and never enters the closure.
  # virtchd itself stays, inert (only started by a ch:/// connection).
  # https://github.com/NixOS/nixpkgs/blob/90465a9eff07498f9617c2a97f2a048a421ea0e7/nixos/modules/virtualisation/libvirtd.nix#L573-L575
  # https://github.com/NixOS/nixpkgs/blob/90465a9eff07498f9617c2a97f2a048a421ea0e7/pkgs/by-name/cl/cloud-hypervisor/package.nix#L75-L77
  # https://github.com/cloud-hypervisor/cloud-hypervisor/security/advisories/GHSA-v7p5-939x-236r
  systemd.services.virtchd.path = lib.mkForce [ ];

  # virsh/virt-viewer as non-root otherwise talk to qemu:///session, where the devvm isn't.
  environment.sessionVariables.LIBVIRT_DEFAULT_URI = "qemu:///system";

  # chattr, for devvm/create.sh to turn off btrfs CoW on the images dir.
  # Not on the system path otherwise since the fleet hosts have no ext4.
  environment.systemPackages = [ pkgs.e2fsprogs ];
}
