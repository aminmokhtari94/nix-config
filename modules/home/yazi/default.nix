{ pkgs, ... }:

let
  mediainfoRules = [
    {
      mime = "{audio,video,image}/*";
      run = "mediainfo";
    }
    {
      mime = "application/subrip";
      run = "mediainfo";
    }
  ];

  # Text-only preview of office docs; docx2txt as fallback when pandoc chokes on a .docx
  officeRules = [
    {
      url = "*.docx";
      run = ''piper -- pandoc -t plain --columns="$w" "$1" 2>/dev/null || docx2txt "$1"'';
    }
    {
      url = "*.{odt,rtf,epub}";
      run = ''piper -- pandoc -t plain --columns="$w" "$1"'';
    }
  ];
in
{
  # Terminal file browser with image/video/audio preview (kitty graphics, via tmux passthrough)
  programs.yazi = {
    enable = true;
    # HM's wrapper uses a 5-X mktemp template, which busybox mktemp rejects; see programs.zsh below
    enableZshIntegration = false;

    # nixpkgs' yazi wrapper already ships ffmpeg, imagemagick, poppler, resvg, chafa, 7zz
    extraPackages = with pkgs; [
      mediainfo
      exiftool
      mpv
      pandoc
      python3Packages.docx2txt
    ];

    plugins = {
      inherit (pkgs.yaziPlugins) mediainfo piper;
    };

    settings = {
      mgr = {
        show_hidden = true;
        sort_dir_first = true;
        linemode = "mtime";
      };

      preview = {
        max_width = 1200;
        max_height = 1800;
      };

      plugin = {
        prepend_preloaders = mediainfoRules;
        prepend_previewers = mediainfoRules ++ officeRules;
      };

      opener = {
        play = [
          {
            run = "mpv --force-window %s";
            orphan = true;
            desc = "Play (mpv)";
            for = "unix";
          }
        ];
        play-term = [
          {
            run = "mpv --no-video --term-osd-bar %s";
            block = true;
            desc = "Play in terminal (audio only)";
            for = "unix";
          }
        ];
        media-info = [
          {
            run = "mediainfo %s1 | $PAGER";
            block = true;
            desc = "Show media info";
            for = "unix";
          }
        ];
      };

      open.prepend_rules = [
        {
          mime = "audio/*";
          use = [
            "play-term"
            "play"
            "media-info"
            "reveal"
          ];
        }
        {
          mime = "video/*";
          use = [
            "play"
            "play-term"
            "media-info"
            "reveal"
          ];
        }
      ];
    };

    keymap.mgr.prepend_keymap = [
      {
        on = "<F3>";
        run = "plugin mediainfo -- toggle-metadata";
        desc = "Toggle media preview metadata";
      }
    ];
  };

  # `y`: open yazi and cd into the directory it was left in
  programs.zsh.initContent = ''
    function y() {
      local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
      command yazi "$@" --cwd-file="$tmp"
      if cwd="$(<"$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
        builtin cd -- "$cwd"
      fi
      rm -f -- "$tmp"
    }
  '';
}
