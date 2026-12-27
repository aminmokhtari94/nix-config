{
  callPackage,
  writeShellApplication,
  runCommandLocal,
  quickshell,
  qt6,
  coreutils,
  curl,
  findutils,
  fzf,
  jq,
  util-linux,
  emrooz ? callPackage ../emrooz { },
}:

# Video screensaver with Apple's macOS/tvOS aerials and the emrooz clock on top.
# Any input closes it.
#
#   aerials            play the downloaded videos, shuffled
#   aerials stop       close it
#   aerials catalog    browse, download and delete videos
#   aerials download   fetch the starter set
#
# Videos live in ~/Videos/Screensaver (or $AERIALS_DIR); any other video dropped
# there joins the playlist. catalog.json lists the 1080p HEVC files on Apple's
# own server, whose certificate is signed by Apple's root rather than a public CA.
let
  config = runCommandLocal "aerials-config" { } ''
    cp -r ${emrooz.qml} $out
    chmod -R u+w $out
    cp ${./shell.qml} $out/shell.qml
  '';
in
writeShellApplication {
  name = "aerials";
  runtimeInputs = [
    quickshell
    coreutils
    curl
    findutils
    fzf
    jq
    util-linux
  ];
  text = ''
    dir="''${AERIALS_DIR:-$HOME/Videos/Screensaver}"
    catalog=${./catalog.json}

    videos() {
      [ -d "$dir" ] || return 0
      find "$dir" -maxdepth 1 -type f \
        \( -iname '*.mov' -o -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.webm' \)
    }

    start() {
      AERIALS_PLAYLIST="$(videos | jq -Rnc --slurpfile catalog "$catalog" '
        [inputs | . as $file | (split("/") | last | sub("\\.[^.]+$"; "")) as $id
          | (first($catalog[0][] | select(.id == $id)) // {name: $id, caption: ""})
          | {file: $file, name, caption}]')"
      export AERIALS_PLAYLIST
      export NIXPKGS_QT6_QML_IMPORT_PATH="${qt6.qtmultimedia}/lib/qt-6/qml"
      export QT_PLUGIN_PATH="${qt6.qtmultimedia}/lib/qt-6/plugins"
      exec quickshell --no-duplicate --path ${config}
    }

    # Reads catalog ids from stdin. Interrupted downloads resume next time.
    download() {
      mkdir -p "$dir"
      exec 9>"$dir/.lock"
      flock -n 9 || { echo "Another download is already running" >&2; exit 1; }
      local id url label failed=0
      while read -r id; do
        [ -f "$dir/$id.mov" ] && continue
        IFS=$'\t' read -r url label < <(jq -r --arg id "$id" \
          '.[] | select(.id == $id) | [.url, "\(.name), \(.caption) (\(.mb) MB)"] | @tsv' "$catalog")
        echo "$label"
        if curl --fail --progress-bar --retry 5 --retry-all-errors --continue-at - \
            --cacert ${./apple-root-ca.pem} --output "$dir/$id.mov.part" "$url"; then
          mv "$dir/$id.mov.part" "$dir/$id.mov"
        else
          failed=1
        fi
      done
      return "$failed"
    }

    catalog() {
      local rows picked key ids
      rows="$(videos | jq -Rnr --slurpfile catalog "$catalog" '
        def pad(n): (. + " " * n)[:n];
        [inputs | split("/") | last | sub("\\.[^.]+$"; "")] as $have
        | $catalog[0][]
        | [.id, (if IN(.id; $have[]) then "✓" else " " end), (.category | pad(10)),
           (.name | pad(34)), "\(.mb) MB" + "  " + .caption] | @tsv')"
      picked="$(fzf --multi --delimiter='\t' --with-nth=2.. --expect=ctrl-x --layout=reverse \
        --header='Tab select · Enter download · Ctrl-X delete · ✓ already downloaded' <<<"$rows")" || exit 0
      key="$(head -n1 <<<"$picked")"
      ids="$(tail -n+2 <<<"$picked" | cut -f1)"
      if [ "$key" = ctrl-x ]; then
        while read -r id; do rm -f -- "$dir/$id.mov" "$dir/$id.mov.part"; done <<<"$ids"
      else
        download <<<"$ids"
      fi
    }

    case "''${1:-start}" in
      start) start ;;
      stop) quickshell kill --path ${config} >/dev/null 2>&1 || true ;;
      catalog) catalog ;;
      download) jq -r '.[] | select(.starter) | .id' "$catalog" | download ;;
      *) echo "usage: aerials [start|stop|catalog|download]" >&2; exit 2 ;;
    esac
  '';
}
