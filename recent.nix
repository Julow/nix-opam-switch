{ pkgs, lib }:

# Finds more recent versions of OCaml and tools when they are not available in
# 'pkgs'.
with lib;

let
  # TODO: Fetch something when I have network
  recent_nixpkgs = fetchTarball {
    # Check that the packages are built in the cache:
    # https://hydra.nixos.org/search?query=ocaml_5_5
    url =
      "https://github.com/NixOS/nixpkgs/archive/88895805fb77651bb079c61f70592064093a66bf.tar.gz";
    sha256 = "sha256:0nbngssxvrrjlmsjjy7babb03f4r0r5v1z4j1jj90ij3ckm669g1";
  };

  find_versioned_attributes = version_of_attr: prefix: attrs:
    mapAttrs' (name: val: nameValuePair (version_of_attr name val) val)
    (filterAttrs (n: _: hasPrefix prefix n) attrs);

  find_ocamlPackages_version = attrs:
    find_versioned_attributes (name: val:
      if name == "ocamlPackages" then "default" else val.ocaml.meta.branch)
    "ocamlPackages" (builtins.removeAttrs attrs [
      # Removed versions
      "ocamlPackages_4_00_1"
      "ocamlPackages_4_01_0"
      "ocamlPackages_4_02"
      "ocamlPackages_4_03"
      "ocamlPackages_4_04"
      "ocamlPackages_4_05"
      "ocamlPackages_4_06"
      "ocamlPackages_4_07"
      "ocamlPackages_4_08"
    ]);

  find_ocamlformat_version = attrs:
    find_versioned_attributes (_: val: val.version) "ocamlformat_" attrs // {
      default = attrs.ocamlformat;
    };

  recent_ocaml-ng =
    pkgs.callPackage (recent_nixpkgs + "/pkgs/top-level/ocaml-packages.nix")
    { };

  # Some versions of OCamlformat should come from
  # [pkgs.ocaml-ng.ocamlPackages_4_14] only.
  ocamlformat_post_500 = attrs:
    find_ocamlformat_version (builtins.removeAttrs attrs [
      "ocamlformat_0_19_0"
      "ocamlformat_0_20_0"
      "ocamlformat_0_20_1"
      "ocamlformat_0_21_0"
      "ocamlformat_0_22_4"
      "ocamlformat_0_23_0"
      "ocamlformat_0_24_1"
      "ocamlformat_0_25_1"
      "ocamlformat_0_26_0"
      "ocamlformat_0_26_1"
      "ocamlformat_0_26_2"
    ]);

in {
  ocamlPackages_per_version = find_ocamlPackages_version (recent_ocaml-ng)
    // find_ocamlPackages_version pkgs.ocaml-ng;

  ocamlformat_versions = ocamlformat_post_500 recent_ocaml-ng.ocamlPackages
    // find_ocamlformat_version pkgs.ocaml-ng.ocamlPackages_4_14
    // ocamlformat_post_500 pkgs.ocaml-ng.ocamlPackages;
}
