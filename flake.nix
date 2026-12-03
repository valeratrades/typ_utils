{
  inputs.v_flakes.url = "github:valeratrades/v_flakes?ref=v1.6";

  outputs = { self, v_flakes }:
    v_flakes.flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import v_flakes.default_nixpkgs { inherit system; };
        typ = v_flakes.typ { inherit pkgs; src = ./.; lsp = true; };
      in
      {
        devShells.default = pkgs.mkShell {
          packages = typ.enabledPackages;
          shellHook = v_flakes.utils.unwrapShellHook typ.shellHook + ''
            cp -f ${v_flakes.files.gitignore { inherit pkgs; langs = [ ]; }} ./.gitignore
          '';
        };
      });
}
