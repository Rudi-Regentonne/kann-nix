# Disk layout for Frank (Framework 13 internal NVMe).

{ ... }:

{
  mySystem.disk = {
    enable = true;
    device = "/dev/nvme0n1";
    luksLabel = "FRANKROOT";
    luksName = "frank-crypt";
  };
}
