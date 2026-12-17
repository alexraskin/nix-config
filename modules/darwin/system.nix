{
  pkgs,
  primaryUser,
  hostname,
  ...
}:
{
  system.stateVersion = 6;

  networking = {
    computerName = hostname;
    hostName = hostname;
    localHostName = hostname;
  };

  system.primaryUser = primaryUser;

  # nix-darwin has no NTP option; systemsetup writes /etc/ntp.conf for timed.
  system.activationScripts.postActivation.text = ''
    /usr/sbin/systemsetup -setnetworktimeserver time.aws.com >/dev/null
    /usr/sbin/systemsetup -setusingnetworktime on >/dev/null
  '';

  programs.zsh.enable = true;

  users.users.${primaryUser} = {
    home = "/Users/${primaryUser}";
    shell = pkgs.zsh;
  };

  environment = {
    systemPath = [
      "/opt/homebrew/bin"
    ];
    pathsToLink = [ "/Applications" ];
  };
}
