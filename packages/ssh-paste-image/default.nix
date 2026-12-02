{
  writeShellScriptBin,
  wl-clipboard,
  openssh,
  libnotify,
  coreutils,
  gnugrep,
}:

# Upload the image in the local Wayland clipboard to a remote host over ssh,
# then put the remote path in the clipboard. Paste that path into a remote
# Claude Code session (Ctrl+Shift+V) and it is attached as an image.
#
#   ssh-paste-image [host]   (default: remote-work)
writeShellScriptBin "ssh-paste-image" ''
  set -euo pipefail
  host="''${1:-remote-work}"
  dir=/tmp/clip
  file="$dir/$(${coreutils}/bin/date +%Y%m%d-%H%M%S).png"

  notify() { ${libnotify}/bin/notify-send -a ssh-paste-image "$@"; }

  if ! ${wl-clipboard}/bin/wl-paste --list-types | ${gnugrep}/bin/grep -q '^image/png$'; then
    notify "No PNG image in clipboard"
    exit 1
  fi

  if ! ${wl-clipboard}/bin/wl-paste --type image/png \
      | ${openssh}/bin/ssh -o BatchMode=yes -o ConnectTimeout=5 "$host" \
          "mkdir -p $dir && chmod 700 $dir && cat > $file"; then
    notify -u critical "Upload to $host failed"
    exit 1
  fi

  printf '%s' "$file" | ${wl-clipboard}/bin/wl-copy
  notify "Image uploaded to $host" "$file (path copied, paste it)"
''
