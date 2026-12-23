# Contributing to zenith

Thanks for helping. Small, focused pull requests are easiest to review and merge.

## Before you start

- Search existing [issues](https://github.com/zaeemali272/zenith/issues) and
  [pull requests](https://github.com/zaeemali272/zenith/pulls) first.
- For anything larger than a small fix, open an issue first so we can agree on
  the approach before you spend time on it.
- Look for issues labelled `good first issue` if you are new here.

## Development setup

Clone your fork, then follow the NixOS or Arch installation section in
`README.md`. Test installer changes in a VM or on a spare install first — the
installer modifies system packages and configuration. For Nix changes, evaluate
before switching:

```bash
nix eval .#nixosConfigurations.vm.config.system.build.toplevel.drvPath
```

## Making a change

1. Fork the repo and create a branch from `main`
   (for example `fix/wallpaper-picker` or `feat/new-widget`).
2. Keep the change scoped to one thing. Match the existing style of the files
   you touch; do not reformat unrelated code.
3. Do not commit personal machine details (hostnames, usernames, tokens,
   absolute home paths) or generated files.
4. Run the checks below and note the result in your pull request.
5. Open a pull request against `main` and fill in the template. Screenshots or
   a short recording help a lot for visual changes.

## Checks

```bash
bash -n install.sh update.sh        # syntax-check shell scripts you touched
shellcheck --severity=warning <script>
```

CI runs on every pull request. If CI fails for a reason unrelated to your
change, say so in the PR instead of force-pushing repeatedly.

## Repository layout

- `dots/` — user dotfiles (Hyprland, kitty, fish, btop, yazi, starship)
- `modules/`, `hosts/`, `pkgs/`, `flake.nix`, `vars.nix` — NixOS configuration
- `install.sh`, `install.py`, `update.sh`, `scripts/` — Arch installer and helpers
- `assets/`, `Pictures/` — screenshots and wallpapers

## Reporting bugs

Use the bug report template and include your distro, versions, steps to
reproduce, and relevant logs. The more exact the reproduction, the faster the fix.

By contributing, you agree that your contributions are licensed under the
same license as this repository (see `LICENSE`).
