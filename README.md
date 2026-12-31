# helium-nix

[Helium](https://helium.computer) for NixOS and Nix, on x86_64 and aarch64 Linux.

It is Helium's own release build, repackaged and not recompiled. A GitHub
workflow looks for a new release every day and takes it only when, on both
architectures:

- the download carries a valid signature from [Helium's key](signing-key.asc)
- the package builds
- the browser starts and runs a page

## Try it

```sh
nix run github:LashaKamadadze/helium-nix
```

## Install it

```nix
# flake.nix
inputs.helium = {
  url = "github:LashaKamadadze/helium-nix";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

```nix
# configuration.nix, with `inputs` in specialArgs
nixpkgs.overlays = [ inputs.helium.overlays.default ];
environment.systemPackages = [ pkgs.helium ];
```

`nix flake update helium` brings the newest version.

Chromium's switches go in an override, as for the browsers in nixpkgs:

```nix
pkgs.helium.override { commandLineArgs = "--enable-features=AcceleratedVideoEncoder"; }
```

## Licence

The packaging is [MIT](LICENSE). Helium itself is GPL-3.0, with parts under
BSD-3-Clause.
