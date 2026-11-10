{
  description = "rodySHELL: Hyprland + Quickshell rice";

  outputs = { self, ... }: {
    nixosModules.default = import ./nix/module.nix;
    nixosModules.rodyshell = self.nixosModules.default;
  };
}
