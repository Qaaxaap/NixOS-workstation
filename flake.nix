{
  description = "QaaxaapServer — NixOS workstation";

  inputs = {
    # stable 分支。qq 与 wechat 走仓库内自打包，不依赖 unstable。
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # PolyStrata 引擎由项目自己的 flake 编译，产物的 ELF 解释器和 RUNPATH
    # 指向该 flake 锁定的 nixpkgs 里的 glibc、gcc 和 CUDA 13.0。用同一个
    # tarball 把这份 nixpkgs 引入系统闭包，保证这些 store 路径不会被 GC 回收。
    polystrataNixpkgs.url = "https://releases.nixos.org/nixpkgs/nixpkgs-26.11pre1109744.4fe25e12eb9f/nixexprs.tar.zst";
  };

  outputs = { self, nixpkgs, polystrataNixpkgs, ... }:
    let
      system = "x86_64-linux";

      polystrataPkgs = import polystrataNixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          cudaSupport = true;
        };
      };

      config = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = {
          polystrataRuntime = {
            glibc = polystrataPkgs.glibc;
            gccLib = polystrataPkgs.gcc.cc.lib;
            cuda = polystrataPkgs.cudaPackages_13_0.cudatoolkit;
            backendGccLib = polystrataPkgs.cudaPackages_13_0.backendStdenv.cc.cc.lib;
          };
        };
        modules = [
          ./hosts/workstation
        ];
      };
    in
    {
      # 主机名与 QaaxaapServer 一致，nh 的默认推断可直接命中。
      # workstation 保留作语义别名，nixos-rebuild 两种写法都可用。
      nixosConfigurations = {
        QaaxaapServer = config;
        workstation = config;
      };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;
    };
}
