# os2

[![Build and Push the Container Images](https://github.com/Suikaaah/os2/actions/workflows/build.yml/badge.svg)](https://github.com/Suikaaah/os2/actions/workflows/build.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A [Fedora Silverblue](https://fedoraproject.org/atomic-desktops/silverblue/)
image with a custom toolset already baked in.

Silverblue is an image-based desktop: the operating system is one immutable
image that you boot into, and updating means downloading a new image rather than
upgrading individual packages. os2 is that image, rebuilt every night, so
the software below is part of the OS instead of something you layer on top of it
after every install.

## Variants

| Image | Pull from | Use it when |
| --- | --- | --- |
| `os2` | `ghcr.io/suikaaah/os2` | You use Intel or AMD graphics. |
| `os2-nvidia` | `ghcr.io/suikaaah/os2-nvidia` | You have an NVIDIA card, want the proprietary driver, and can [turn Secure Boot off](#secure-boot-and-the-nvidia-variant). |

Every build publishes two tags:

| Tag | Example | What it is for |
| --- | --- | --- |
| `latest` | `latest` | What you normally want — follows the nightly build. |
| Build date | `2026-12-01` | Pin to, or roll back to, a particular day's build. |

A dated tag is the UTC day the build ran, so it names the last build of that
day: pushing to `main` on a day the nightly already ran moves the tag onto the
newer image. Today's can still move that way; any earlier one is settled.

## What is inside

On top of stock Silverblue:

- **Repositories** — RPM Fusion (free and nonfree),
  Flathub, and the vendor repositories for the packages below (COPRs for
  `keyd` and Ghostty, Anthropic's repository for Claude Code, Tailscale's
  repository).
- **Desktop** — [Ghostty](https://ghostty.org/) as the one terminal, in place of
  the Ptyxis that Silverblue ships; `ibus-mozc` for Japanese input.

  GLib picks the terminal for a `Terminal=true` desktop entry off a fixed list
  that names Ptyxis and not Ghostty, so the image also carries
  `xdg-terminal-exec` — the first name on that list, and the one that then goes
  looking for whichever terminal is actually installed.

  Firefox is removed as well, so the image ships without a browser; install
  one from Flathub.
- **IO** — `keyd`, `input-remapper`
- **Networking** — [Tailscale](https://tailscale.com/), with `tailscaled`
  enabled; run `sudo tailscale up` once to join your tailnet.
- **Development** — `gh`, `fzf`, `rustup`, `opam`, `neovim`, `python3-neovim`,
  and [Claude Code](https://claude.com/claude-code) from its `latest` channel
- **TeX** — TeX Live's `medium` scheme (`texlive-scheme-medium`): LaTeX with
  the recommended and math collections, pdfTeX, XeTeX, LuaTeX and `latexmk`
- **Security** — the [Bitwarden CLI](https://bitwarden.com/help/cli/) (`bw`),
  the standalone binary from Bitwarden's latest release
- **Gaming and media** — Steam, and full `ffmpeg` swapped in for `ffmpeg-free`
  so hardware and patent-encumbered codecs work.

The NVIDIA variant additionally builds `nvidia-kmod` against the image's exact
kernel, blacklists `nouveau` and `nova_core`, carries `nvidia-smi` (from
`xorg-x11-drv-nvidia-cuda`, held at the driver's version), and installs the
[NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/)
(with `nvidia-cdi-refresh` enabled for automatic CDI generation and
`no-cgroups = true` for rootless Podman).

## Installing

> [!WARNING]
> Rebasing replaces your operating system. Your `/home` and your Flatpaks are
> untouched, but packages you layered with `rpm-ostree install` are not carried
> over. You can always roll back — see [Rolling back](#rolling-back).

From an existing Fedora Silverblue installation:

```sh
sudo rpm-ostree rebase ostree-unverified-registry:ghcr.io/suikaaah/os2:latest
sudo systemctl reboot
```

For the NVIDIA variant, use `ghcr.io/suikaaah/os2-nvidia:latest`
instead, and read [Secure Boot and the NVIDIA variant](#secure-boot-and-the-nvidia-variant)
first.

On a system that already ships `bootc`, this is equivalent:

```sh
sudo bootc switch --transport registry ghcr.io/suikaaah/os2:latest
sudo systemctl reboot
```

If you are not on an atomic Fedora desktop yet, install
[Fedora Silverblue](https://fedoraproject.org/atomic-desktops/silverblue/) first
and then rebase.

### Secure Boot and the NVIDIA variant

> [!IMPORTANT]
> The NVIDIA variant needs Secure Boot turned off.

The NVIDIA kernel module is built in CI and is not signed with any key your
firmware trusts. With Secure Boot on, the kernel refuses to load it, and because
`nouveau` and `nova_core` are blacklisted as well, the card is left with no
driver at all. A machine whose only GPU is the NVIDIA card falls back to a basic
framebuffer with software rendering.

Check before you rebase:

```sh
mokutil --sb-state
```

If it prints `SecureBoot enabled`, turn Secure Boot off in your firmware
settings first. If you have already rebased with it on, the previous deployment
is still in the GRUB menu; see [Rolling back](#rolling-back).

## Updating

Updates are automatic once you are rebased — the same mechanism Silverblue
already uses. To pull one immediately:

```sh
sudo rpm-ostree upgrade
sudo systemctl reboot
```

The images are rebuilt every night at 00:00 UTC, so a new build lands roughly
daily. Downloads are small: the image is
[rechunked](https://github.com/hhd-dev/rechunk) before publishing, which splits
it into stable, package-aligned layers so a nightly update transfers only the
layers that actually changed instead of the whole image.

## Rolling back

To boot the previous deployment once, pick it from the GRUB menu at startup. To
go back permanently:

```sh
sudo rpm-ostree rollback
sudo systemctl reboot
```

To return to stock Silverblue:

```sh
sudo rpm-ostree rebase fedora:fedora/45/x86_64/silverblue
sudo systemctl reboot
```

Replace `45` with the release the image was built from (`FEDORA_VERSION` in the
`Containerfile`).

To follow one day's build rather than `latest`, rebase onto a dated tag from the
[package page](https://github.com/Suikaaah/os2/pkgs/container/os2):

```sh
sudo rpm-ostree rebase ostree-unverified-registry:ghcr.io/suikaaah/os2:YYYY-MM-DD
```

## Verifying the images

Published images are signed with [cosign](https://github.com/sigstore/cosign).
Verify a pull against the `cosign.pub` in this repository:

```sh
cosign verify --key cosign.pub --new-bundle-format ghcr.io/suikaaah/os2:latest
```

Signatures are attached as Sigstore bundles rather than legacy `.sig` tags, so
this needs cosign 2.6 or newer. cosign 3 reads bundles by default; on 2.x the
`--new-bundle-format` flag is what makes it look for one.

Rebasing still uses the `ostree-unverified-registry:` transport shown above.
rpm-ostree only checks a signature when the image itself carries a matching
policy, which means shipping `cosign.pub` at `/etc/pki/containers/` with an
entry in `/etc/containers/policy.json` — until then the transport has to be told
not to expect one.

If you fork this, generate your own pair. The private key and its password go
straight into the fork's Actions secrets and never touch your disk, leaving only
`cosign.pub` to commit:

```sh
podman run --rm --user 0:0 \
  -e GITHUB_TOKEN="$(gh auth token)" \
  -e COSIGN_PASSWORD="$(head -c 32 /dev/urandom | base64)" \
  -v .:/work:z -w /work \
  gcr.io/projectsigstore/cosign:v3.0.6 \
  generate-key-pair github://<owner>/<repo>
```

`--user 0:0` maps container root back to your own uid under rootless podman, so
`cosign.pub` comes out owned by you rather than unwritable. `COSIGN_PASSWORD` is
required even though you never need to know it: cosign encrypts the key before
uploading, and prompts for a password it cannot read without a terminal. Signing
switches itself on as soon as `COSIGN_PRIVATE_KEY` exists; without it the
signing steps are skipped and the build is unchanged.

## Building locally

You need `podman` (or `buildah`) and enough disk for a full Silverblue image.
Build with root so the result can be inspected and mounted the same way CI does:

```sh
sudo podman build --file Containerfile --tag os2 .
```

The NVIDIA variant builds on top of the image you just made, so build the base
first:

```sh
sudo podman build --file Containerfile.nvidia --tag os2-nvidia .
```

To build against a different Fedora release, override the build argument:

```sh
sudo podman build --build-arg FEDORA_VERSION=44 --file Containerfile --tag os2 .
```

Each Containerfile ends with `bootc container lint`, so a build that succeeds is
also a valid bootable container.

## Layout

```
Containerfile           the main image
Containerfile.nvidia    the NVIDIA variant, built from the main image
build/base.sh           repositories, packages and desktop defaults for the main image
build/nvidia-kmod.sh    builds nvidia-kmod against the image's kernel
build/nvidia.sh         installs the built driver, nvidia-smi, and NVIDIA Container Toolkit; blacklists nouveau and nova_core
.github/workflows/build.yml
                        nightly build, rechunk, push and sign
```

Changing what the image contains almost always means editing `build/base.sh`.

## Acknowledgements

Shout out to Xiu

## License

[MIT](LICENSE)
