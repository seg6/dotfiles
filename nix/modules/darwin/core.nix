# What every Mac has.
{
  imports = [ ../common.nix ];

  nix.settings.trusted-users = [ "@admin" ];
  nix.optimise.automatic = true;
  nix.gc = {
    automatic = true;
    interval = {
      Weekday = 0;
      Hour = 4;
      Minute = 0;
    };
    options = "--delete-older-than 30d";
  };
}
