{ lib, fetchfossil, pkgsi686Linux }:
let
  tomo-el-fuego = pkgsi686Linux.stdenv.mkDerivation {
    pname = "tomo-el-fuego-emu";
    version = "dev";
    src = ./.;
    buildInputs = with pkgsi686Linux; [
      binutils
      xorg.libX11
      xorg.libXext
    ];
    # see utils/tomo-dev.sh
    buildPhase = ''
      export iroot=`pwd`
      export syshost=Linux
      export objtype=386
      export PATH=$iroot/$syshost/$objtype/bin:$PATH
      ./makemk.sh
      mk mkdirs
      mk nuke
      mk install
    '';
    installPhase = ''
      mkdir -p $out
      cp -R `pwd`/* $out/
    '';
  };
in
pkgsi686Linux.stdenv.mkDerivation {
  pname = "tomo-el-fuego";
  version = "dev";
  buildInputs = [ tomo-el-fuego ];
  unpackPhase = "true";
  installPhase = ''
    mkdir -p $out/bin
    echo "#! ${pkgsi686Linux.stdenv.shell}" >> "$out/bin/emu"
    echo "${tomo-el-fuego}/Linux/386/bin/emu -r${tomo-el-fuego} \$@" >> $out/bin/emu
    chmod 0755 "$out/bin/emu"
  '';
}
