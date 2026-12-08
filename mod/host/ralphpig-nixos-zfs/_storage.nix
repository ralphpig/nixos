# Hand-maintained disk layout: ZFS root pool (native encryption), ext4 /boot,
# vfat ESP, randomly-encrypted swap. All on one Samsung 980 PRO.
#
# From scratch (as first set up; the ZFS commands are from `zpool history rpool`):
#
#   DISK=/dev/disk/by-id/nvme-Samsung_SSD_980_PRO_1TB_S5P2NU0T801384D
#   sgdisk --zap-all $DISK
#   sgdisk -n1:0:+512M -t1:EF00 -c1:esp   $DISK
#   sgdisk -n2:0:+1G   -t2:8300 -c2:boot  $DISK
#   sgdisk -n3:0:+32G  -t3:8200 -c3:swap  $DISK  # no filesystem: random key each boot
#   sgdisk -n4:0:0     -t4:BF00 -c4:rpool $DISK
#
#   mkfs.fat -F 32 -n esp $DISK-part1
#   mkfs.ext4 -L boot $DISK-part2
#
#   zpool create -O encryption=on -O keyformat=passphrase -O keylocation=prompt \
#     -O compression=zstd -O atime=off -O xattr=sa -O acltype=posixacl \
#     -O mountpoint=none -o ashift=12 rpool $DISK-part4
#
# Then each dataset with the command beside its mount below, parents first.
# They inherit everything from rpool, including mountpoint=none: NixOS mounts
# them (zfsutil).
let
  disk = "/dev/disk/by-id/nvme-Samsung_SSD_980_PRO_1TB_S5P2NU0T801384D";

  zfsMount = dataset: {
    device = "rpool/${dataset}";
    fsType = "zfs";
    options = [ "zfsutil" ];
  };
in
{
  fileSystems = {
    "/" = zfsMount "root"; # zfs create rpool/root
    "/nix" = zfsMount "nix"; # zfs create rpool/nix
    "/home" = zfsMount "home"; # zfs create rpool/home
    "/var" = zfsMount "var"; # zfs create rpool/var
    "/var/log" = zfsMount "var/log"; # zfs create rpool/var/log

    # Steam library (added once in Steam → Settings → Storage). Its own
    # top-level dataset, so sending rpool/home or rpool/var never includes
    # games, which can always be downloaded again. Large records for large files.
    # Under /srv: Steam's container only shares /home, /mnt, /opt, /run/media
    # and /srv, and refuses library folders anywhere else (e.g. /var).
    # zfs create -o recordsize=1M rpool/games
    "/srv/games" = zfsMount "games" // {
      options = [
        "zfsutil"
        "nofail" # boots without it
        # nofail drops this ordering; keep it so tmpfiles (below) creates
        # steam/ on the dataset, not in the directory under it
        "x-systemd.before=local-fs.target"
      ];
    };

    "/boot" = {
      device = "${disk}-part2";
      fsType = "ext4";
    };

    "/boot/efi" = {
      device = "${disk}-part1";
      fsType = "vfat";
      options = [
        "fmask=0022"
        "dmask=0022"
      ];
    };
  };

  swapDevices = [
    {
      device = "${disk}-part3";
      randomEncryption.enable = true;
      randomEncryption.allowDiscards = true;
    }
  ];

  # Owned by the user Steam runs as
  systemd.tmpfiles.rules = [ "d /srv/games/steam 0755 ralphpig users -" ];

  # ZFS
  networking.hostId = "650a68ba"; # required for zfs; head -c4 /dev/urandom | od -A none -t x4

  boot = {
    loader.efi.efiSysMountPoint = "/boot/efi";

    supportedFilesystems = [ "zfs" ];
    initrd.supportedFilesystems = [ "zfs" ];

    zfs = {
      requestEncryptionCredentials = true;
      # It is highly recommended to set it to `false`, the new default from 26.11 on, to reduce the risk of data loss.
      forceImportRoot = false;
    };

    kernelParams = [
      "zfs.zfs_arc_max=8589934592" # cap ARC at 8 GiB
      "nohibernate" # cannot hibernate with zfs
    ];
  };

  services.zfs = {
    autoScrub.enable = true;
    trim.enable = true; # NVMe TRIM for the pool
  };
}
