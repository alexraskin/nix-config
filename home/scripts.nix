{ pkgs, ... }:
let
  inherit (pkgs.pog) pog;

  rip = pog {
    name = "rip";
    description = "save a video stream to a file with ffmpeg, without re-encoding";
    arguments = [
      {
        name = "url";
        description = "URL to stream the video from";
      }
      {
        name = "output";
        description = "output file (default: video.mp4)";
      }
    ];
    runtimeInputs = [ pkgs.ffmpeg ];
    script = helpers: ''
      url="''${1:-}"
      [[ -z "$url" ]] && die "missing URL to stream the video from (see --help)" 1
      output_name="''${2:-video.mp4}"

      ffmpeg -i "$url" -c copy -bsf:a aac_adtstoasc "$output_name"
    '';
  };

  rip-yt = pog {
    name = "rip-yt";
    description = "download the best available MP4 of a video with yt-dlp";
    arguments = [
      {
        name = "url";
        description = "video URL, e.g. https://www.youtube.com/watch?v=phRn9Thc1zc";
      }
    ];
    flags = [
      {
        name = "dir";
        description = "directory to save the video in";
        argument = "DIR";
        default = "$HOME/documents/youtube-videos";
      }
      {
        name = "browser";
        description = "browser to read cookies from";
        argument = "BROWSER";
        default = "chrome";
      }
    ];
    runtimeInputs = [
      pkgs.yt-dlp
      pkgs.ffmpeg
      pkgs.coreutils
    ];
    script = helpers: ''
      url="''${1:-}"
      [[ -z "$url" ]] && die "missing video URL (see --help)" 1

      mkdir -p "$dir"

      yt-dlp -f "bestvideo[ext=mp4][vcodec^=avc1]+bestaudio[ext=m4a]/best[ext=mp4]" \
        --merge-output-format mp4 \
        -o "$dir/%(title)s.%(ext)s" \
        --cookies-from-browser "$browser" "$url"
    '';
  };
in
{
  home.packages = [
    rip
    rip-yt
  ];
}
