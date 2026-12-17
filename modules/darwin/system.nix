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

  system.activationScripts.postActivation.text = ''
    {
      /usr/sbin/systemsetup -setnetworktimeserver time.aws.com
      /usr/sbin/systemsetup -setusingnetworktime on
    } 2>&1 >/dev/null | { grep -v 'InternetServices.m' >&2 || true; }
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
