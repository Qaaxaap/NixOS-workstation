{
  config,
  lib,
  pkgs,
  ...
}:
let
  tokenFile = "/var/lib/frpc/token";
  # mihomo 按这个 UID 把 frpc 的流量排除出 TUN。改这里时同步修改
  # scripts/update-mihomo.sh 里的 tun.exclude-uid。
  frpcUid = 397;

  unit = name: tunnelId: {
    description = "OpenFrp tunnel ${name}";
    after = [
      "network-online.target"
      "mihomo.service"
    ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "simple";
      Restart = "always";
      RestartSec = 10;
      # 隧道进程被 OOM killer 杀掉会导致公网服务失联，给最高豁免。
      OOMScoreAdjust = -1000;
      User = "frpc";
      Group = "frpc";
      # token 文件保持 root:root 0600。systemd 以 root 读取后，交给服务用户。
      LoadCredential = "token:${tokenFile}";
      ExecStart = "${pkgs.writeShellScript "frpc-${name}" ''
        exec ${pkgs.frpc-of}/bin/frpc-of -n -u "$(cat "$CREDENTIALS_DIRECTORY/token")" -p ${tunnelId}
      ''}";
    };
  };
in
{
  users.users.frpc = {
    isSystemUser = true;
    uid = frpcUid;
    group = "frpc";
  };
  users.groups.frpc = { };

  # 首次部署后写入访问密钥：echo TOKEN > /var/lib/frpc/token
  systemd.tmpfiles.rules = [
    "d /var/lib/frpc 0700 root root - -"
    "f ${tokenFile} 0600 root root - -"
  ];

  # 三条隧道：SSH、MC 主服、Aeronautics 服。
  systemd.services = {
    frpc-ssh = unit "ssh" "1240050";
    frpc-mc = unit "mc" "1208618";
    frpc-aeronautics = unit "aeronautics" "1234928";
  };
}
