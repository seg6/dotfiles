# Rex, the terminal multiplexer, from its maker's flake. Its module installs
# the command, writes Rex's terminfo entry, and adds a guard to ~/.ssh/config
# so that ssh from a Rex terminal doesn't hand other machines a terminal type
# they don't know. The first `rex` starts a server that exits after its last
# session; `services.rex.enable` (Linux) would keep one running instead.
{ inputs, ... }:
{
  flake.modules.homeManager.rex = {
    imports = [ inputs.rex.homeModules.default ];
    programs.rex.enable = true;
  };
}
