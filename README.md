<div align="center">

# dotfiles

https://github.com/user-attachments/assets/59e6e13a-2784-4033-a26d-a175ce9936ee

</div>

```sh
git clone https://github.com/seg6/dotfiles ~/workspace/personal/dotfiles
~/workspace/personal/dotfiles/bootstrap
```

## Workstation authentication

On `workstation`, bootstrap runs [workstation-login](tools/workstation-login)
as the desktop user. It clones [nod](https://github.com/seg6/nod) at the
pinned commit beside dotfiles. If the installed vaultd lacks picker support,
it also clones [vaultd](https://github.com/seg6/vaultd) at v0.5.0 and
builds the Arch package. Existing checkouts are reused as-is. Update them
yourself or set `NOD_SOURCE` and `VAULTD_SOURCE` to other local checkouts.

Bootstrap installs nod from source. It enables user lingering and grants this account
access to the fixed FIDO adapter before login. The workstation profile uses
Face ID. Processes running as the same user can request that adapter. Phone
approval is still required.

The greeter reads a one-byte hint from `/run/nod/greeter`. The workstation
tmpfiles rule recreates it at boot. Folio shows whether the workstation is
waiting for networking, waiting for the phone or requesting approval.
Key selection and authentication still go through PAM.

Bootstrap installs the Folio greeter, checks both Hyprland configurations
and deploys PAM after the matching desktop files. Existing pairings and
vault credentials stay on the machine. On a fresh machine, pair the phone
and enroll the keys separately. Use the account password for initial login.

After bootstrap, verify the installed files and service configuration.

```sh
tools/workstation-login --check
vaultctl doctor
```

For a new vault, run `vaultctl setup`, save the recovery code, enroll the key
with `vaultctl key add`, then run `sudo vaultd-system on "$USER"`. When upgrading
from a version without locked verification, restart the core and session
and unlock once to prepare the existing keys.

```sh
sudo systemctl restart "vaultd@$(id -u).service"
systemctl --user restart vault-session.service
vaultctl unlock
```

The [workstation PAM files](system/workstation/etc/pam.d) give greetd and
Folio permission to unlock the vault with the key. Sudo and polkit (including
`run0`) use `key verify_only` and leave the vault's lock state unchanged.
Hyprland starts `vault-polkit-agent` through `polkit-agent` once per session.

Folio and greetd use `key picker`. Deploy the matching Folio files before
enabling the PAM option. The greeter gets its own copy of the shared QML
files at install time. Only enable this option in clients that understand
the picker conversation.

Vaultd prefers the most recently enrolled or successfully used available
key. With multiple keys, click a name or use ←, → or Tab to switch.
The mark follows the method reported by vaultd. A single key needs no
selector. With no available key the password prompt opens directly.
A timeout or three failed attempts also lead to the password prompt.

Open nod on the phone for approval. Keep a hardware key or the account
password available if the phone is unreachable. The greeter launches its
own Hyprland with `start-hyprland -- --config /etc/greetd/hyprland.lua`.

Folio starts when the compositor has exported its display. Both compositors
use the current palette before the first Folio frame. The greeter skips
the desktop portal and exits before the user session opens. The lock
screen keeps its own success animation timing.

Preview the greeter without starting a login session.

```sh
FOLIO_GREETER_DEMO=1 qs -p dotfiles/linux/quickshell/folio-greeter
```
