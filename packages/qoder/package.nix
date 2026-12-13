{ callPackage, lib }:

callPackage ./common.nix { } {
  pname = "qoder";
  appName = "Qoder";
  homepage = "https://qoder.com/qoder";
  changelog = "https://changelog.qoder.com/app";
  sources = (lib.importJSON ./hashes.json).sources;
}
