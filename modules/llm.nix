 { config, pkgs, lib, ... }:

# 本地大模型服务，每个模型一个 systemd 服务，手动启动（GPU 只有一张，同一时间只跑一个）。
#   systemctl start llama-qwen        # llama.cpp 模型
#   systemctl start polystrata-clover # PolyStrata 模型
#   systemctl stop <name>
# 所有服务互相 Conflicts：启动一个会自动停掉其他。
#
# llama.cpp 来自 /mnt/data/llm 的 flake（CUDA sm_89 专用构建），用 nix develop 启动。
# PolyStrata 的 Python venv 在 /mnt/data-blue/polystrata/.venv（通过项目目录符号链接使用）。

let
  hddModels = "/mnt/data/llm-models";
  projectDir = "/home/Qaaxaap/Projects/PolyStrata";
  dataDir = "/mnt/data-blue";
  llamaFlake = "/mnt/data/llm";
  nixBin = "/run/current-system/sw/bin/nix";

  llamaModels = {
    qwen = {
      file = "Qwen3.5-9B-Q4_K_M.gguf";
      port = 8090;
      args = [ "-ngl" "99" "-c" "131072" "-fa" "on" "-np" "1" "-t" "12" "--jinja" ];
      description = "Qwen3.5-9B 官方版（中文写作）";
    };
    humanizer = {
      file = "humanizer-12b-IQ3_XXS-QAT.gguf";
      port = 8091;
      args = [ "-ngl" "99" "-c" "8192" "-fa" "on" "-np" "1" "-t" "12" ];
      description = "humanizer-12B（去 AI 味改写）";
    };
    webnovel = {
      file = "Qwen3.5-27B-WebNovel-Writer-zh-Q4_K_M.gguf";
      port = 8092;
      args = [ "-c" "49152" "-fa" "on" "-np" "1" "-t" "12" "--fit" "on" "-fitt" "1024" "--jinja" ];
      description = "Qwen3.5-27B-WebNovel-Writer-zh（中文西幻网文）";
    };
    abliterated = {
      file = "Qwen3.5-9B-abliterated-Q4_K_M.gguf";
      port = 8094;
      args = [ "-ngl" "99" "-c" "131072" "-fa" "on" "-np" "1" "-t" "12" "--jinja" ];
      description = "Qwen3.5-9B-abliterated（无拒绝，研究用）";
    };
    heretic = {
      file = "Qwen3.5-27B-uncensored-heretic-v2-MTP-Q4_K_M.gguf";
      port = 8095;
      args = [ "-c" "49152" "-fa" "on" "-np" "1" "-t" "12" "--fit" "on" "-fitt" "1024"
               "--spec-type" "draft-mtp" "--spec-draft-n-max" "2" "--jinja" ];
      description = "Qwen3.5-27B-heretic-v2（无审查 + MTP）";
    };
  };

  allUnits = [ "polystrata-clover" "polystrata-qwen38" ]
    ++ lib.mapAttrsToList (n: _: "llama-${n}") llamaModels;

  modelService = { name, desc, execStart }: {
    description = desc;
    wantedBy = [ ];
    after = [ "network.target" ];
    serviceConfig = {
      Type = "simple";
      User = "Qaaxaap";
      WorkingDirectory = projectDir;
      ExecStart = execStart;
      Environment = [
        "HOME=/home/Qaaxaap"
        "LD_LIBRARY_PATH=/run/opengl-driver/lib"
      ];
      Restart = "on-failure";
      RestartSec = 10;
      OOMScoreAdjust = -500;
    };
    unitConfig = {
      Conflicts = map (u: "${u}.service") (lib.filter (u: u != name) allUnits);
    };
  };
in
{
  systemd.services =
    (lib.mapAttrs'
      (name: m: lib.nameValuePair "llama-${name}"
        (modelService {
          name = "llama-${name}";
          desc = "llama.cpp: ${m.description}";
          execStart = "${nixBin} develop ${llamaFlake} --command llama-server"
            + " -m ${hddModels}/${m.file}"
            + " ${lib.concatStringsSep " " m.args}"
            + " --host 127.0.0.1 --port ${toString m.port}";
        }))
      llamaModels)
    // {
      polystrata-clover = modelService {
        name = "polystrata-clover";
        desc = "PolyStrata: Clover-35B-A3B-Preview APEX-I-NANOPLUS";
        execStart = "${projectDir}/.venv/bin/python ${projectDir}/serve/server.py"
          + " --engine strata"
          + " --config ${projectDir}/strata-clover-apex-i-nanoplus.json"
          + " --port 8080";
      };
      polystrata-qwen38 = modelService {
        name = "polystrata-qwen38";
        desc = "PolyStrata: Qwen3.8-Flash-Next Q2_0";
        execStart = "${projectDir}/.venv/bin/python ${projectDir}/serve/server.py"
          + " --engine strata"
          + " --config ${projectDir}/strata-q2_0.json"
          + " --port 8080";
      };
    };
}
