# Disk layout for Heinz (Desktop NVMe).

{ ... }:

{
  mySystem.disk = {
    enable = true;
    device = "/dev/nvme0n1";
    luksLabel = "HEINZROOT";
    luksName = "heinz-crypt";
  };
}
