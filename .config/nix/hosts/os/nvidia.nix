{ config, ... }: {
  hardware = {
    graphics.enable = true;

    nvidia = {
      modesetting.enable = true;
      open = true;
      nvidiaSettings = true;
      package = config.boot.kernelPackages.nvidiaPackages.stable;
    };
  };

  # Wayland セッションでも、NVIDIA ドライバの有効化に必要
  services.xserver.videoDrivers = [ "nvidia" ];
}
