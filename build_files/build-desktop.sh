#!/bin/bash
set -ouex pipefail

# shellcheck source=/dev/null
source /ctx/lib-verify.sh

# Desktop variants:
# Includes: chezmoi, starship, 1password, VSCode, and programming tools

dnf5 -y copr enable atim/starship
dnf5 -y copr enable scottames/ghostty
# terra (enabled by default in the bazzite base image) also ships ghostty;
# so give ghostty copr winning priority.
dnf5 config-manager setopt 'copr:copr.fedorainfracloud.org:scottames:ghostty.priority=50'

# https://code.visualstudio.com/docs/setup/linux#_rhel-fedora-and-centos-based-distributions
rpm --import https://packages.microsoft.com/keys/microsoft.asc
dnf5 config-manager addrepo --id=code \
  --set=name="Visual Studio Code" \
  --set=baseurl=https://packages.microsoft.com/yumrepos/vscode \
  --set=gpgkey=https://packages.microsoft.com/keys/microsoft.asc \
  --set=gpgcheck=1 --set=type=rpm-md

# https://support.1password.com/install-linux/#fedora-or-red-hat-enterprise-linux
rpm --import https://downloads.1password.com/linux/keys/1password.asc
# shellcheck disable=SC2016 # $basearch is dnf's variable, not the shell's
dnf5 config-manager addrepo --id=1password \
  --set=name="1Password Stable Channel" \
  --set=baseurl='https://downloads.1password.com/linux/rpm/stable/$basearch' \
  --set=gpgkey=https://downloads.1password.com/linux/keys/1password.asc \
  --set=gpgcheck=1 --set=repo_gpgcheck=1

# https://support.mozilla.org/en-US/kb/install-firefox-linux#w_install-firefox-rpm-package-recommended
dnf5 config-manager addrepo --id=mozilla \
  --set=baseurl=https://packages.mozilla.org/rpm/firefox \
  --set=gpgkey=https://packages.mozilla.org/rpm/firefox/signing-key.gpg \
  --set=gpgcheck=1 --set=repo_gpgcheck=0 --set=priority=10

# https://code.claude.com/docs/en/setup#dnf
dnf5 config-manager addrepo --id=claude-code \
  --set=name="Claude Code" \
  --set=baseurl=https://downloads.claude.ai/claude-code/rpm/stable \
  --set=gpgkey=https://downloads.claude.ai/keys/claude-code.asc \
  --set=gpgcheck=1

# https://github.com/aaddrick/claude-desktop-debian#using-dnf-repository-fedorarhel---recommended
# shellcheck disable=SC2016 # $basearch is dnf's variable, not the shell's
dnf5 config-manager addrepo --id=claude-desktop-unofficial \
  --set=name="Claude Desktop (unofficial packaging)" \
  --set=baseurl='https://pkg.claude-desktop-debian.dev/rpm/$basearch' \
  --set=gpgkey=https://pkg.claude-desktop-debian.dev/KEY.gpg \
  --set=gpgcheck=1 --set=repo_gpgcheck=1

# https://keybase.io/docs/the_app/install_linux
# The package's %post writes its own keybase.repo (plain-http baseurl) unless
# /etc/default/keybase already exists; an empty one is the documented opt-out.
dnf5 config-manager addrepo --id=keybase \
  --set=name=Keybase \
  --set=baseurl=https://prerelease.keybase.io/rpm/x86_64 \
  --set=gpgkey=https://keybase.io/docs/server_security/code_signing_key.asc \
  --set=gpgcheck=1
touch /etc/default/keybase

# https://grafana.com/docs/alloy/latest/set-up/install/linux/
# Alloy ships disabled; openvox-control's profile::alloy configures and
# enables it on the nodes that have a Grafana Cloud token.
dnf5 config-manager addrepo --id=grafana \
  --set=name=grafana \
  --set=baseurl=https://rpm.grafana.com \
  --set=gpgkey=https://rpm.grafana.com/gpg.key \
  --set=gpgcheck=1 --set=repo_gpgcheck=1

DESKTOP_PACKAGES=(
    # I'd prefer non-flatpak browser so I can do 1password desktop integration easier
    firefox

    # 1Password (Integrations struggle in Flatpak install)
    1password
    1password-cli

    # terminal
    ghostty

    # LLM CLI + desktop app
    claude-code
    claude-desktop-unofficial

    # Keybase client, KBFS and GUI (prerelease.keybase.io)
    keybase

    # GUI apps pulled off Flathub: thin RPMs over Qt/KDE/GTK libs already in the image
    calibre
    flatseal
    gnome-firmware
    gnome-font-viewer
    gwenview
    haruna
    kcalc
    mediawriter
    rssguard
    vlc

    # Discover, for KDE Store add-on updates only (discover-kns-update.timer).
    # No flatpak/rpm-ostree/packagekit backends: Bazaar, bootc and Puppet own
    # those. The notifier is skipped too: kns has no notifier plugin, so
    # Discover's own "update automatically" never fires for add-ons.
    plasma-discover
    plasma-discover-kns

    # host python3 modules for ~/Code/personal-brief scripts
    python3-websockets

    # Grafana Cloud metrics/journal agent (rpm.grafana.com)
    alloy

    # YubiKey: SSH CA signing over PKCS#11, and yubikey-agent (built below).
    # ykpers and the two yubikey-*-gui/-qt tools are end-of-life upstream.
    opensc
    pcsc-lite-devel # builds yubikey-agent
    pinentry-qt     # its PIN prompt
    yubico-piv-tool # libykcs11; unlike opensc it can sign with retired slots
    yubikey-manager
)

DESKTOP_TERRA_PACKAGES=(

    # Fave prompt
    starship

    # Other stuff (terra)
    lazyssh

    # Programming stuff I find handy
    code
    gh
    git-filter-repo
    git-koji # terra
    git-lfs
    golang
    golang-bin
    golang-docs
    jq
    libffi-devel
    nodejs
    nodejs-npm
    perl-App-cpanminus
    perl-CPAN
    perltidy
    pre-commit
    ripgrep
    ruby-devel
    rubygem-puppet-lint-doc
    rubygem-puppet-lint
    rubygem-rspec
    rubygems
    rubygems-devel
    ruff
    ShellCheck
    sqlite
    sqlite-analyzer
    sqlite-debug
    sqlite-doc
    sqlite-tools
    uv
    yamllint
    yq


    # Handy tools
    fzf
    thefuck
    plocate
    mtr
    netcat
    rclone
    tldr

    # Prefer "native" over flathub so Rich Presence works better (terra)
    vesktop
    discord

    # Various (de)compression tools
    bzip2
    bzip3
    bzip3-grep
    bzip3-tools
    gzip
    ncompress

    # Website thingy
    hugo
    sass # terra; Dart Sass, hugo >= 0.170 needs it on PATH

    # GUI apps pulled off Flathub (terra). lact needs a root daemon with direct
    # GPU access, which the Flatpak can only approximate.
    lact
    protonplus

    # Fan control (terra) — same pair bazzite's ujust install-coolercontrol
    # layers. The daemon serves its own web UI; the GUI is optional below.
    coolercontrold
    liquidctl
)

# Installed the same way but not verified: Fedora's shfmt is orphaned and
# missing from F45. terra's coolercontrol GUI can need a newer Qt than the
# versionlocked base (5.2.0 wants Qt 6.12), so --skip-broken drops it until
# the base catches up.
DESKTOP_TERRA_PACKAGES_OPTIONAL=(
    shfmt
    coolercontrol
    kontainer # terra build lags base Qt bumps (needs Qt private API)
)

# Services I like to be sure are set up
DESKTOP_SYSTEMCTL=(
    chrony-wait.service
    coolercontrold.service
    lactd.service
    man-db-cache-update.service
    man-db-restart-cache-update.service
    plocate-updatedb.timer
    podman.socket
)

dnf -y install --skip-unavailable "${DESKTOP_PACKAGES[@]}"
dnf -y install --skip-unavailable --skip-broken --enable-repo=terra \
    "${DESKTOP_TERRA_PACKAGES[@]}" "${DESKTOP_TERRA_PACKAGES_OPTIONAL[@]}"

systemctl enable "${DESKTOP_SYSTEMCTL[@]}"

# keybase's %post queues its repo-fixing cron script with `at`; the job and
# the script would rewrite the image's keybase.repo to plain http on hosts.
rm -f /etc/cron.daily/keybase /var/spool/at/a*
# The /keybase redirector mount needs both; %post sets them up but ignores its
# own failures.
test -u /usr/bin/keybase-redirector
test -d /keybase

# Fails the build if the binary does not run (or "alloy" resolved to some
# other package).
/usr/bin/alloy --version

# yubikey-agent: no repo we use packages it, so build the pinned release.
# Go checks the source against sum.golang.org. The user unit ships in
# system_files, not enabled.
# renovate: datasource=go depName=filippo.io/yubikey-agent
YUBIKEY_AGENT_VERSION=v0.2.0
HOME=/tmp GOPATH=/tmp/go GOBIN=/usr/bin GOTOOLCHAIN=local \
    GOPROXY=https://proxy.golang.org GOSUMDB=sum.golang.org \
    go install -trimpath "filippo.io/yubikey-agent@${YUBIKEY_AGENT_VERSION}"
# Loads libpcsclite, so this fails the build if the binary does not run.
/usr/bin/yubikey-agent -h

# alloy's RPM scriptlet runs useradd instead of shipping sysusers.d. A host's
# /etc/passwd is already locally modified, so the 3-way /etc merge keeps the
# host's copy and the image's alloy user never reaches it. sysusers creates it
# at boot, before tmpfiles recreates /var/lib/alloy owned by it.
echo 'u alloy - "Grafana Alloy" /var/lib/alloy' >/usr/lib/sysusers.d/freizzite-alloy.conf

systemctl --global enable discover-kns-update.timer

# steamdeck-dsp's handheld audio profiles. They copy into /usr/local, which
# the Containerfile makes read-only, so they fail every boot; and no profile
# exists for desktop boards anyway. The deck variant keeps them.
systemctl mask pipewire-workaround.service wireplumber-workaround.service \
    pipewire-sysconf.service wireplumber-sysconf.service

# redirect $HOME because starship and 1password/op really like to write cache files under /root/
HOME=/var/tmp starship completions fish > /etc/fish/completions/starship.fish
HOME=/var/tmp starship completions bash > /etc/bash_completion.d/starship

HOME=/var/tmp op --cache=false completion fish > /etc/fish/completions/op.fish
HOME=/var/tmp op --cache=false completion bash > /etc/bash_completion.d/op

npm completion > /etc/bash_completion.d/npm

# The HOME=/var/tmp redirects above leave dotfiles (and an op daemon socket)
# behind. /var/tmp is not a build mount, so they ship in the image and
# `bootc container lint` flags them under var-tmpfiles.
rm -rf /var/tmp/.config /var/tmp/.cache /var/tmp/.local

# Fail the build if any requested package didn't actually get installed.
# Both lists: `--skip-unavailable` silently drops anything unresolvable, so
# an unverified list is a list that can quietly go missing.
verify_packages_installed "${DESKTOP_PACKAGES[@]}" "${DESKTOP_TERRA_PACKAGES[@]}"
