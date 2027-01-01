{ username, ... }:
{
  services.openssh = {
    enable = true;
    ports = [ 2222 ];
    openFirewall = false;

    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 2222 ];

  users.users.${username}.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDG5lkB/Y5N51w0mvUMLaLVXhyFlJt74ETSEQ63yQdLf hatch"
  ];
}
