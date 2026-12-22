{ lib, pkgs, ... }:
let
  comfyui = pkgs.comfyui;

  extraModelPaths = pkgs.writeText "comfyui-extra-model-paths.yaml" ''
    ai_image:
      base_path: /mnt/data/ai-models/
      is_default: true
      checkpoints: checkpoints
      loras: loras
  '';
in
{
  # 单卡 12GB 显存，ComfyUI 与本地 LLM 服务互斥（在 modules/llm.nix 中互相 Conflicts）。
  # 手动启动：systemctl start comfyui
  systemd.services.comfyui = {
    description = "ComfyUI image generation server";
    wantedBy = [ ];
    after = [ "network.target" ];
    serviceConfig = {
      Type = "simple";
      User = "Qaaxaap";
      WorkingDirectory = "/var/lib/comfyui";
      StateDirectory = "comfyui";
      ExecStart = lib.escapeShellArgs [
        "${comfyui}/bin/comfyui"
        "--listen" "127.0.0.1"
        "--port" "8188"
        "--base-directory" "/var/lib/comfyui"
        "--extra-model-paths-config" extraModelPaths
        "--disable-pinned-memory"
        "--cache-ram" "2"
      ];
      Environment = [
        "HOME=/home/Qaaxaap"
        "LD_LIBRARY_PATH=/run/opengl-driver/lib"
      ];
      Restart = "on-failure";
      RestartSec = 10;
      OOMScoreAdjust = -500;
    };
    unitConfig = {
      RequiresMountsFor = [ "/mnt/data" ];
    };
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/comfyui 0755 Qaaxaap users -"
    "d /var/lib/comfyui/output 0755 Qaaxaap users -"
    "d /var/lib/comfyui/input 0755 Qaaxaap users -"
    "d /var/lib/comfyui/temp 0755 Qaaxaap users -"
    "d /var/lib/comfyui/user 0755 Qaaxaap users -"
    "d /var/lib/comfyui/models 0755 Qaaxaap users -"
    "d /var/lib/comfyui/custom_nodes 0755 Qaaxaap users -"
  ];
}
