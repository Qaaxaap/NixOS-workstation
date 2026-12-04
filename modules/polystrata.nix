{ config, pkgs, lib, ... }:
{
  # PolyStrata：本地大模型服务（Qwen3.8-Flash-Next 等）。
  # 引擎和模型在 /mnt/data-blue，Python venv 在 HDD（/mnt/data-blue/polystrata/.venv，
  # 通过项目目录的 .venv 符号链接使用），宿主机不装 CUDA Toolkit。
  #
  # 启动：systemctl start polystrata
  # 日志：journalctl -u polystrata -f
  # 改模型/端口：改下面 services.polystrata.model / port 后 nixos-rebuild switch。
  #
  # 引擎由 setup.sh 用 PolyStrata 的 devShell 编译一次（nix develop 提供 CUDA 13.0），
  # 编译产物的 RUNPATH 指向 nix store 的 CUDA 库，运行时只需补驱动库路径。

  options.services.polystrata = {
    enable = lib.mkEnableOption "PolyStrata local LLM server";

    model = lib.mkOption {
      type = lib.types.str;
      default = "qwen3.8-flash-next-q2_0";
      description = "run config 名称（对应项目目录的 strata-<model>.json，由 setup.sh 生成）";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "监听端口（只绑 127.0.0.1）";
    };
  };

  config = lib.mkIf config.services.polystrata.enable {
    systemd.services.polystrata = {
      description = "PolyStrata LLM server (${config.services.polystrata.model})";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];

      serviceConfig = {
        Type = "simple";
        User = "Qaaxaap";
        WorkingDirectory = "/home/Qaaxaap/Projects/PolyStrata";
        ExecStart = "/home/Qaaxaap/Projects/PolyStrata/.venv/bin/python "
          + "/home/Qaaxaap/Projects/PolyStrata/serve/server.py "
          + "--engine strata "
          + "--config /home/Qaaxaap/Projects/PolyStrata/strata-${config.services.polystrata.model}.json "
          + "--port ${toString config.services.polystrata.port}";
        Environment = [
          "HOME=/home/Qaaxaap"
          # 驱动库（libcuda.so.1）；CUDA 运行时库由引擎 RUNPATH 指向 nix store
          "LD_LIBRARY_PATH=/run/opengl-driver/lib"
        ];
        Restart = "on-failure";
        RestartSec = 10;
        # 模型加载和长上下文推理内存占用大，降低被 OOM killer 选中的优先级
        OOMScoreAdjust = -500;
      };
    };
  };
}
