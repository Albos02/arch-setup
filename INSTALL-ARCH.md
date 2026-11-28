# Partition-preserving Arch install (Intel/NVIDIA desktop)

These are manual-install instructions because the desktop has **other partitions that must survive**. The destination is the **359 GiB of free space on `/dev/nvme0n1`, from 588 GiB to 948 GiB**. Use the [official Arch installation guide](https://wiki.archlinux.org/title/Installation_guide) alongside this checklist. Nothing in `setup.sh` touches partitions or boot files.

## Before touching partitions

Back up important data before changing the partition table. Create an Arch USB from the [official ISO](https://archlinux.org/download/), boot its **UEFI** entry, and connect to the internet (Ethernet is easiest; for Wi-Fi, use `iwctl`). In the live environment:

```sh
ls /sys/firmware/efi/efivars
ping -c 3 archlinux.org
lsblk -f
parted /dev/nvme0n1 unit GiB print free
```

Check that the Arch USB still shows the same **359 GiB Free Space row at 588–948 GiB** on `/dev/nvme0n1`. `lsblk -f` lists partitions, **not unallocated space**; `parted ... print free` shows the gap. Use manual partitioning rather than a guided “wipe disk” preset.

### What the target's `lsblk -f` currently shows

The target desktop has an Intel CPU and an **RTX 3060 Ti** (Ampere generation). Its reported partitions include:

| Device | Observed role | What to do for now |
| --- | --- | --- |
| `/dev/nvme0n1p1` | FAT32 `SYSTEM`, likely a Windows EFI partition | Preserve |
| `/dev/nvme0n1p3`, `p4` | Windows and recovery | Preserve |
| `/dev/nvme0n1p5` | Btrfs, **mounted at `/` and `/home`**, as well as personal folders | Preserve |
| `/dev/nvme0n1p6` | FAT32, purpose unknown | Preserve |
| `/dev/nvme0n1p7` | ext4, not mounted in this output | Preserve: this is an existing partition, **not** unallocated space |
| `/dev/nvme0n1p9` | 2 GiB FAT32 `OMARCHY_EFI`, currently mounted at `/boot` | Reuse as `/boot/efi`, **without formatting** |
| `/dev/nvme0n1p10` | Btrfs, **same UUID as `p5`** | Preserve |
| `/dev/sda2` | LUKS-encrypted partition on a separate drive | Preserve |
| `/dev/sdb` | Arch ISO USB; `/dev/sdc` is another removable drive | Never select either as the new root |

The identical Btrfs UUID on `p5` and `p10` may mean they are part of the same filesystem. They do not need to be touched. **Do not format `p5`, `p7`, `p10`, or any other existing partition.** The target's existing FAT32 `/boot` is `/dev/nvme0n1p9`; mounting it for the new Arch install does not require formatting it.

## Create an Arch partition in verified free space

From the Arch USB, after confirming the same disk layout, run:

```sh
cfdisk /dev/nvme0n1
```

Select **only the 359 GiB Free space row between `p7` and `p6`**. Choose **New**, use the full free region, and keep the GPT type **Linux filesystem**. Review the resulting table to ensure all existing partitions are still there; choose **Write**, type `yes`, then **Quit**. Run `lsblk -o NAME,SIZE,FSTYPE,LABEL` and identify the **new ~359 GiB partition**. Its number is assigned by the partitioning tool; do not guess it.

Set `ROOT_PART` to that **new ~359 GiB partition only**. The example value below is a placeholder. **`mkfs.ext4` erases the partition you point it at.** Do not run `mkfs` on the EFI partition.

```sh
ROOT_PART=/dev/REPLACE_WITH_NEW_359G_PARTITION
lsblk -o NAME,SIZE,FSTYPE,LABEL "$ROOT_PART" /dev/nvme0n1p9
mkfs.ext4 "$ROOT_PART"
mount "$ROOT_PART" /mnt
mkdir -p /mnt/boot/efi
mount /dev/nvme0n1p9 /mnt/boot/efi
lsblk -f
```

Mounting the existing EFI partition at `/boot/efi` keeps the kernel and initramfs on the new Linux root and leaves existing boot files in place. On a machine booted in legacy BIOS mode, stop and choose the correct boot approach first.

Install the minimal system, Intel microcode, and a separate Arch GRUB boot entry (not the laptop's Limine setup):

```sh
pacstrap -K /mnt base linux linux-firmware intel-ucode grub efibootmgr networkmanager sudo git nano
genfstab -U /mnt >> /mnt/etc/fstab
arch-chroot /mnt
```

The following commands are **inside the chroot**. Replace `Europe/Zurich` and `en_US.UTF-8` if you prefer another timezone or locale. In `nano /etc/locale.gen`, uncomment the chosen UTF-8 locale; in `visudo`, uncomment `%wheel ALL=(ALL:ALL) ALL`.

```sh
ln -sf /usr/share/zoneinfo/Europe/Zurich /etc/localtime
hwclock --systohc
nano /etc/locale.gen
locale-gen
printf 'LANG=en_US.UTF-8\n' > /etc/locale.conf
printf 'arch-desktop\n' > /etc/hostname
passwd
useradd -m -G wheel -s /bin/bash albos02
passwd albos02
EDITOR=nano visudo
systemctl enable NetworkManager
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Arch
grub-mkconfig -o /boot/grub/grub.cfg
exit
```

Check the commands and GRUB output for errors before rebooting. GRUB is installed as a separate `Arch` UEFI entry; other OS entries may need to be selected using the firmware boot menu. Later you can configure GRUB OS detection if wanted. Unmount with `umount -R /mnt` and reboot; remove the USB stick. Log in as `albos02`, confirm networking, then follow [README.md](README.md) to transfer the setup and run it. `setup.sh` asks which app categories to install (core is the default; the rest are optional) and sets dark mode by default. Installing core also enables a password login screen for the next boot; it starts Hyprland automatically after you authenticate. Until then, you can run `start-hyprland` from a login shell.

## NVIDIA selection

The target's **RTX 3060 Ti** is Ampere generation, so the setup script's `--nvidia` flag selects the appropriate `nvidia-open` driver for the stock Arch `linux` kernel. Verify the driver after setup with `nvidia-smi` and reboot before starting Hyprland. If your UEFI has Secure Boot enabled, unsigned Arch boot files/modules may not boot or load without additional Secure Boot setup.
