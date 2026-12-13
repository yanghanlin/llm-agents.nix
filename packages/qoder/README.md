# Qoder on Ubuntu

On Ubuntu 24.04, AppArmor restricts the user namespaces used by Chromium's sandbox.
Both Qoder editions ship a profile for their executable in the Nix store.
An administrator can enable it with the following commands from this flake:

```sh
pkg=qoder # Use qoder-cn for the CN edition.
out=$(nix build --no-link --print-out-paths ".#$pkg")
sudo install -m 0644 "$out/etc/apparmor.d/$pkg-nix" "/etc/apparmor.d/$pkg-nix"
sudo apparmor_parser --replace "/etc/apparmor.d/$pkg-nix"
```

Repeat after an update that changes the store path. AppArmor loads the installed
profile from `/etc/apparmor.d` on subsequent boots. Hosts that already permit
unprivileged user namespaces can launch Qoder directly.
