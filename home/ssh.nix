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
        LocalForward = [
          {
            bind.port = 8080;
            host.address = "192.168.189.3";
            host.port = 80;
          }
          {
            bind.port = 51234;
            host.address = "192.168.189.3";
            host.port = 51234;
          }
          {
            bind.port = 5002;
            host.address = "192.168.189.3";
            host.port = 502;
          }

        ];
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
