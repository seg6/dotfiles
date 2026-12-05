# Who these machines are for: the one account on each, and the name, address
# and key that are signed with. Everything that names the person reads it here.
{ lib, ... }:
{
  options.me = lib.mkOption {
    type = lib.types.attrs;
    readOnly = true;
  };

  config.me = {
    user = "null";
    name = "seg6";
    email = "hi@seg6.space";
    key = ../../dotfiles/common/ssh/seg6.pub;
  };
}
