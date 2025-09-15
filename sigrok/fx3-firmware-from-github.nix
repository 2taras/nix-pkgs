{ lib, stdenv, fetchFromGitHub }:

/*
  A helper derivation to collect firmware files from a specific GitHub commit.

  This is intended for local/private use where you want to pin certain firmware
  binaries that already exist in a repository at a given commit, and stage them
  under $out/share/sigrok-firmware for consumption by libsigrok/pulseview.

  Usage example:

    let
      fx3Fw = pkgs.callPackage ./flakes/sigrok/fx3-firmware-from-github.nix {
        # no overrides here
      } {
        owner   = "someuser";
        repo    = "some-firmware-repo";
        rev     = "deadbeefcafebabefeedface0123456789abcdef"; # commit SHA
        hash    = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="; # SRI hash for the tarball at that commit
        # Optional subdir where firmware lives inside the repo:
        subdir  = "firmware/binaries";
        # Explicit list of paths to copy from the repo, and optional rename:
        paths = [
          # As-is filename (dest will be basename of "from")
          "cypress-fx3.fw"
          # Rename to a specific destination filename:
          { from = "alt/cypress-fx3-signed.fw"; to = "cypress-fx3.fw"; }
        ];
        pname   = "fx3-firmware";
        version = "git-${builtins.substring 0 7 rev}";
      };

    in fx3Fw

  Notes:
  - This derivation does NOT fetch from arbitrary URLs; it pins to a specific GitHub commit.
  - The license for what you fetch is not enforced here; you are responsible for ensuring
    that you have the right to use and redistribute any firmware you collect this way.
  - By default we mark the output as unfree to avoid accidental redistribution.

  Parameters:
    owner   : GitHub owner (string)
    repo    : GitHub repository (string)
    rev     : Commit SHA or ref (string)
    hash    : SRI sha256 for the tarball at that commit (string)
    paths   : List of file paths to copy from the repo. Each item can be:
              - a string "path/in/repo"
              - an attrset { from = "path/in/repo"; to = "dest-name.ext"; }
    subdir  : Optional subdirectory inside the repo to prepend to all "from" paths (string or null)
    pname   : Output name (default: "fx3-firmware")
    version : Output version (default: rev)
*/

{ owner
, repo
, rev
, hash
, paths
, subdir ? null
, pname ? "fx3-firmware"
, version ? rev
}:

let
  # Normalize the mappings into { from, to or null }
  mappings =
    map
      (p: if builtins.isAttrs p then
            { from = p.from; to = if p ? to then p.to else null; }
          else
            { from = p; to = null; })
      paths;

  # Base names for default destination when `to` is not provided
  baseNameOf = p: lib.last (lib.splitString "/" p);

  installedNames =
    map (m: if m.to != null then m.to else baseNameOf m.from) mappings;

  # Serialized "from|to" lines for the install script
  serialized =
    lib.concatStringsSep "\n"
      (map (m:
        if m.to != null
        then "${m.from}|${m.to}"
        else "${m.from}|"
      ) mappings);

  src = fetchFromGitHub {
    inherit owner repo rev;
    # Hash must be the SRI for the tarball at rev
    sha256 = null; # set via "hash" below for older nix; kept for compatibility
    hash = hash;
  };

  subPath = if subdir == null || subdir == "" then "" else "${subdir}/";
in
stdenv.mkDerivation {
  inherit pname version src;

  # We don't build anything; we just collect/copy files
  dontConfigure = true;
  dontBuild = true;
  dontFixup = false;
  enableParallelBuilding = false;
  strictDeps = true;

  # Minimal tools come from stdenv; no extra buildInputs are required.
  nativeBuildInputs = [ ];

  installPhase = ''
    runHook preInstall
    dst="$out/share/sigrok-firmware"
    mkdir -p "$dst"

    # Copy each mapping line-by-line: "from|to"
    while IFS= read -r line; do
      [ -z "$line" ] && continue
      from="$(printf '%s' "$line" | cut -d '|' -f1)"
      to="$(printf '%s' "$line" | cut -d '|' -f2)"

      srcPath="$src/${subPath}$from"
      if [ -n "$to" ]; then
        dest="$dst/$to"
      else
        bn="$(basename "$from")"
        dest="$dst/$bn"
      fi

      if [ ! -e "$srcPath" ]; then
        echo "error: firmware source path not found in repo: $srcPath" >&2
        exit 1
      fi

      install -Dm644 "$srcPath" "$dest"
      echo "installed: $dest"
    done <<'EOF_MAPPINGS'
${serialized}
EOF_MAPPINGS

    runHook postInstall
  '';

  # Optional sanity-check of output content
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    dst="$out/share/sigrok-firmware"
    if [ ! -d "$dst" ]; then
      echo "error: $dst missing" >&2
      exit 1
    fi
    if ! ls -A "$dst" >/dev/null 2>&1; then
      echo "error: $dst is empty" >&2
      exit 1
    fi
    runHook postInstallCheck
  '';

  passthru = {
    upstream = {
      inherit owner repo rev;
    };
    files = installedNames;
    firmwareDir = "share/sigrok-firmware";
  };

  meta = with lib; {
    description = "Helper to collect firmware files from a pinned GitHub commit into share/sigrok-firmware";
    longDescription = ''
      This derivation fetches a specific GitHub repository at a pinned commit
      and copies selected files into $out/share/sigrok-firmware. It is meant to
      help local/private builds of sigrok-related firmware that already exists
      in a repository at known commits. You must ensure that your usage complies
      with the firmware's license terms.
    '';
    homepage = "https://github.com/${owner}/${repo}";
    # Mark unfree to avoid accidental redistribution via public channels.
    license = licenses.unfree;
    platforms = platforms.unix;
    maintainers = [ ];
  };
}
