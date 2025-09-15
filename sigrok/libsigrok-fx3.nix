{
  lib,
  stdenv,
  fetchFromGitHub,
  autoreconfHook,
  pkg-config,
  libzip,
  glib,
  libusb1,
  libftdi1,
  check,
  libserialport,
  doxygen,
  glibmm,
  python3,
  hidapi,
  libieee1284,
  bluez,
  sigrok-firmware-fx2lafw,
  fx3Firmware ? null,
}:

/*
  libsigrok-fx3 (git fork snapshot)

  This variant builds libsigrok from an FX3-enabled fork that incorporated the
  changes proposed in upstream PR #148 (Cypress FX3 support).

  IMPORTANT:
  - The FX3 firmware is NOT included or redistributed by this package.
  - You are responsible for obtaining any required firmware, and for complying
    with its license. Do not bundle non-redistributable firmware into a Nix
    derivation. Place firmware at runtime where libsigrok expects it, or point
    tools to it explicitly.

  Hash placeholder:
  - Replace <commit> with a specific commit hash from the fork.
  - Replace the sha256 below with the correct SRI hash for that commit tarball.
    You can compute it with:
      nix-prefetch-url --unpack \
        https://github.com/ashwinnaircy/libsigrok/archive/<commit>.tar.gz
    and convert to SRI if needed:
      nix hash to-sri --type sha256 <hex_or_base32>

  If C++ bindings fail on the chosen commit, you can disable doInstallCheck or
  ensure doxygen is present (this derivation already includes it).
*/

stdenv.mkDerivation {
  pname = "libsigrok-fx3";
  version = "0.5.2-fx3-unstable";

  src = fetchFromGitHub {
    owner = "ashwinnaircy";
    repo = "libsigrok";
    rev = "<commit>";
    # TODO: replace with the correct SRI hash for the chosen commit
    hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
  };

  enableParallelBuilding = true;
  strictDeps = true;

  nativeBuildInputs = [
    autoreconfHook
    doxygen
    pkg-config
    python3
  ];

  buildInputs = [
    libzip
    glib
    libusb1
    libftdi1
    check
    libserialport
    glibmm
    hidapi
  ] ++ lib.optionals stdenv.hostPlatform.isLinux [
    libieee1284
    bluez
  ];

  postInstall = ''
    mkdir -p "$out/etc/udev/rules.d"
    cp contrib/*.rules "$out/etc/udev/rules.d"

    # Only install redistributable firmware (fx2lafw). FX3 firmware is NOT installed by default.
    mkdir -p "$out/share/sigrok-firmware/"
    cp ${sigrok-firmware-fx2lafw}/share/sigrok-firmware/* "$out/share/sigrok-firmware/" || true
  '' + lib.optionalString (fx3Firmware != null) ''
    # Optionally inject user-provided FX3 firmware artifacts at build time.
    # Accepts either:
    #  - a derivation or directory with share/sigrok-firmware/*, or
    #  - a directory/file containing firmware to be placed under $out/share/sigrok-firmware/
    if [ -d "${fx3Firmware}" ]; then
      if [ -d "${fx3Firmware}/share/sigrok-firmware" ]; then
        cp -r "${fx3Firmware}/share/sigrok-firmware/"* "$out/share/sigrok-firmware/" || true
      else
        cp -r "${fx3Firmware}/"* "$out/share/sigrok-firmware/" || true
      fi
    elif [ -f "${fx3Firmware}" ]; then
      cp "${fx3Firmware}" "$out/share/sigrok-firmware/" || true
    fi
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    # Assert that C++ bindings are included for modern builds.
    [[ -f "$out/include/libsigrokcxx/libsigrokcxx.hpp" ]] \
      || { echo 'C++ bindings were not generated; check configure output / chosen commit'; false; }

    runHook postInstallCheck
  '';

  meta = with lib; {
    description = "Core library of the sigrok suite (FX3 fork variant; firmware not included)";
    longDescription = ''
      This package builds libsigrok from an FX3-enabled fork based on the
      changes proposed in upstream PR #148. It does not ship any FX3 firmware.
      Ensure you comply with all third-party firmware licenses and obtain
      firmware separately if needed. Optionally, pass fx3Firmware to inject
      user-supplied firmware files into $out/share/sigrok-firmware at build time.
    '';
    homepage = "https://sigrok.org/";
    license = licenses.gpl3Plus;
    platforms = platforms.linux ++ platforms.darwin;
    maintainers = with maintainers; [
      bjornfor
      vifino
    ];
  };
}
