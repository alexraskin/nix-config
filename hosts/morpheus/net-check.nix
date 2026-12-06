{ config, ... }:
{
  age.secrets.net-check-env.file = ../../secrets/net-check.env.age;

  virtualisation.oci-containers.containers.net-check-agent = {
    image = "net-check-agent:latest";
    pull = "never";
    environmentFiles = [ config.age.secrets.net-check-env.path ];
    environment = {
      MODE = "agent";
      HEARTBEAT_INTERVAL = "30s";
      HEARTBEAT_TIMEOUT = "90s";
      LISTEN_ADDR = ":8080";
      LISTEN_PORT = "8080";
    };
  };
}
