{ callPackage, lib }:

callPackage ../qoder/common.nix { } {
  pname = "qoder-cn";
  appName = "Qoder CN";
  linuxInstallDir = "Qoder-CN";
  homepage = "https://qoder.cn/qoder";
  changelog = "https://changelog.qoder.cn/app";
  sources = (lib.importJSON ./hashes.json).sources;
}
