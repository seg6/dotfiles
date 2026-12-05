# Written from the running machine. The partitions are named by the identifiers
# in the disk's partition table, which formatting them does not change: the
# install formats the two NixOS takes over and leaves every other one alone.
{ config, ... }:
let
  part = id: "/dev/disk/by-partuuid/${id}";
in
{
  nixpkgs.hostPlatform = "x86_64-linux";

  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "ahci"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.kernelModules = [
    "kvm-amd"
    "i2c-dev"
    "i2c-piix4"
    "tcp_bbr"
    # The board's fan controller, an IT8689E, which the kernel's own it87 does
    # not know and which only answers once ACPI's claim on it is relaxed.
    "it87"
  ];
  boot.extraModulePackages = [
    # Under updates/, where a module is preferred to the kernel's of the same name.
    (config.boot.kernelPackages.it87.overrideAttrs (old: {
      postInstall = (old.postInstall or "") + ''
        for modules in $out/lib/modules/*; do
          mkdir -p $modules/updates
          mv $modules/kernel/drivers/hwmon/it87.ko* $modules/updates/
        done
      '';
    }))
  ];
  boot.kernelParams = [ "acpi_enforce_resources=lax" ];
  boot.kernel.sysctl."net.ipv4.tcp_congestion_control" = "bbr";

  hardware.cpu.amd.updateMicrocode = true;
  # Wi-Fi and Bluetooth (Intel AX210) need firmware the kernel does not carry.
  hardware.enableRedistributableFirmware = true;

  # The 2 TB drive: partitions 4 and 3. The root is encrypted; the boot stage
  # asks for its passphrase, or has the TPM give the key once that is enrolled.
  boot.initrd.luks.devices.root = {
    device = part "3973d9dc-6d28-4468-acd5-918b69b7bb29";
    allowDiscards = true;
  };
  fileSystems."/" = {
    device = "/dev/mapper/root";
    fsType = "ext4";
    options = [ "noatime" ];
  };
  fileSystems."/boot" = {
    device = part "7d7ac959-794c-42e3-965d-09833a4e910f";
    fsType = "vfat";
    options = [ "umask=0077" ];
  };
  # Its partition 2, shared with Windows. Mounted when first opened, so a
  # volume Windows left unclean cannot hold up the boot.
  fileSystems."/mnt/backup" = {
    device = part "f4005622-8bcd-46a7-b56b-402da2a62fc9";
    fsType = "ntfs3";
    options = [
      "rw"
      "force"
      "uid=1000"
      "gid=100"
      "dmask=0077"
      "fmask=0177"
      "windows_names"
      "nofail"
      "x-systemd.automount"
      "x-systemd.device-timeout=10s"
    ];
  };
}
