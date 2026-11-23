{ ... }:

{
  programs.ssh = {
    enable = true;

    settings = {
      "ida" = {
        hostname = "192.168.178.145";
        user = "qajus";
      };

      "renate" = {
        hostname = "192.168.10.1";
        user = "qajus";
      };

      "shrek" = {
        hostname = "31.70.170.178";
        user = "qajus";
      };

      "compute" = {
        hostname = "192.168.10.16";
        user = "qajus";
      };
    };
  };

}
