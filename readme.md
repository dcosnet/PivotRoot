<div class="pv-cover" style="background:#101014; color:#f2efe9; border-radius:6px; padding:12mm 11mm 9mm; min-height:245mm; box-sizing:border-box; display:flex; flex-direction:column; justify-content:space-between; font-family:'Nimbus Sans','DejaVu Sans',Arial,sans-serif;">

  <div>
    <div style="display:flex; justify-content:space-between; align-items:baseline; border-bottom:2px solid #f2570d; padding-bottom:2.5mm;">
      <span style="font-size:9pt; letter-spacing:0.35em; color:#f2efe9;">FIELD&nbsp;MANUAL</span>
      <span style="font-size:9pt; letter-spacing:0.2em; color:#f2570d;">DECEMBER&nbsp;2026</span>
    </div>
    <div style="font-size:62pt; line-height:0.95; font-weight:800; letter-spacing:-0.015em; color:#ffffff; margin-top:11mm;">PIVOT<br>ROOT</div>
    <div style="font-size:14pt; font-weight:700; letter-spacing:0.42em; color:#f2570d; margin-top:7mm;">A&nbsp;VPS&nbsp;STRATEGY</div>
    <div style="font-family:'Crimson','DejaVu Serif',Georgia,serif; font-style:italic; font-size:12.5pt; line-height:1.45; color:#c9c6c0; margin-top:6mm; max-width:88%;">Use the provider's own Linux as a stepping stone to install Source Mage on a rented server — then turn the stone into a fallback root that shares one&nbsp;<span style="font-family:'Inconsolata','DejaVu Sans Mono',monospace; font-style:normal;">/srv</span>.</div>
  </div>

  <div style="display:flex; gap:8mm; margin-top:9mm;">
    <div style="flex:1.25; background:#060609; border:1px solid #2a2a31; border-radius:5px; padding:5mm 5.5mm; font-family:'Inconsolata','DejaVu Sans Mono',monospace; font-size:8.5pt; line-height:1.7; color:#b7b3ac; white-space:pre-wrap;">
<span style="color:#f2570d;">vps:~$</span> systemd-detect-virt
kvm
<span style="color:#f2570d;">vps:~$</span> tar xJf smgl-test-0.63.tar.xz -C /mnt/smgl
<span style="color:#f2570d;">vps:~$</span> chroot /mnt/smgl
<span style="color:#f2570d;">vps:/#</span> cast -r linux
<span style="color:#f2570d;">vps:/#</span> grub-install /dev/vda
Installation finished. No error reported.
<span style="color:#f2570d;">vps:/#</span> reboot
<span style="color:#5d5d66;">[</span><span style="color:#8fd48a;"> OK </span><span style="color:#5d5d66;">]</span> Reached target Source Mage.
<span style="color:#f2570d;">vps:~#</span> findmnt -no SOURCE /
/dev/vda2</div>
    <div style="flex:1;">
      <div style="font-size:8.5pt; letter-spacing:0.3em; color:#f2570d; border-bottom:1px solid #3a3a41; padding-bottom:2mm;">IN&nbsp;THIS&nbsp;ISSUE</div>
      <div style="margin-top:4mm; font-size:9.5pt; line-height:1.5;">
        <div style="margin-bottom:3.5mm;"><span style="color:#f2570d; font-weight:700;">01</span>&nbsp;&nbsp;The chroot tarball: a distro from one archive</div>
        <div style="margin-bottom:3.5mm;"><span style="color:#f2570d; font-weight:700;">02</span>&nbsp;&nbsp;The hostile takeover of the bootloader</div>
        <div style="margin-bottom:3.5mm;"><span style="color:#f2570d; font-weight:700;">03</span>&nbsp;&nbsp;Two roots, one <span style="font-family:'Inconsolata','DejaVu Sans Mono',monospace;">/srv</span>: dual-boot by design</div>
        <div><span style="color:#f2570d; font-weight:700;">04</span>&nbsp;&nbsp;Arm &amp; disarm: a fallback for failed boots</div>
      </div>
    </div>
  </div>

  <div style="margin-top:9mm; border-top:1px solid #3a3a41; padding-top:4mm;">
    <div style="font-size:10.5pt; letter-spacing:0.22em; color:#ffffff; font-weight:700;">JEREMY&nbsp;ANDERSON&nbsp;&nbsp;INFO@DCOS.NET</div>
    <div style="font-size:8.5pt; letter-spacing:0.18em; color:#9a978f; margin-top:2.5mm;">DCOS.NET&nbsp;&nbsp;—&nbsp;&nbsp;OSCILLATEOS.ORG&nbsp;&nbsp;—&nbsp;&nbsp;OSCILLATELABS.ORG</div>
    <div style="font-size:8pt; letter-spacing:0.14em; color:#6f6d66; margin-top:2.5mm;">©&nbsp;2026&nbsp;JEREMY&nbsp;ANDERSON&nbsp;&nbsp;·&nbsp;&nbsp;CC-BY-SA&nbsp;3.0&nbsp;OR&nbsp;GREATER</div>
  </div>

</div>

<div class="pv-pagebreak" style="page-break-after:always; height:0;"></div>

# Pivot Root: A VPS Strategy

<div class="pv-byline">Jeremy Anderson · info@dcos.net · dcos.net — oscillateos.org — oscillatelabs.org</div>

Boot whatever image the VPS company offers, build Source Mage into a second partition from *inside* it, take the bootloader away from it, then replace it with a second Source Mage root that serves as a fallback — the two roots sharing one `/srv` partition.

**About the commands in this document.** This procedure is verified working: it was performed on a live VPS before this guide was written. Version-specific details drift — chroot image names, kernel versions, interface names — so check them against current releases before you start, and read each block before pasting it, above all the ones marked **⚠**. Section 10 records what the written commands were cross-checked against.

**Contents**

1. The idea
2. Before you start
3. Stage 1: partition and install the stepping stone
4. Stage 2: first pivot into partition 2
5. Stage 3: hostile takeover of GRUB
6. Stage 4: second pivot, the fallback
7. Living with two roots
8. Idea: automatic fallback on a failed boot
9. Troubleshooting
10. What was checked, and where

---

## 1. The idea

The name, **pivot root**, has nothing to do with the `pivot_root(2)` syscall. It means using one installed system as a stepping stone for installing another, then pivoting again to turn the stepping stone into a spare.

1. Install whatever Linux the VPS company offers — Debian here — but partition the disk yourself so there is room for a second system.
2. From inside Debian, unpack Source Mage into partition 2 and finish the install in a chroot.
3. Add a Source Mage entry to Debian's GRUB and boot it.
4. From the running Source Mage, install its own GRUB over Debian's: the "hostile takeover". Debian is no longer needed from here on.
5. Empty partition 1 and install a prebuilt Source Mage there too. It becomes a fallback root, and anything under `/srv` is available to both.

Final layout (the disk is `/dev/vda` throughout this document — substitute yours):

| Partition | Size | Mounted on the primary | Mounted on the fallback | Role |
|---|---|---|---|---|
| `/dev/vda1` | ~100 GiB | `/mnt/fallback` (not automatic) | `/` | Debian at first; Source Mage fallback at the end |
| `/dev/vda2` | ~100 GiB | `/` | `/mnt/primary` (not automatic) | Primary Source Mage; owns the bootloader |
| `/dev/vda3` | 16 GiB | swap | swap | Shared swap |
| `/dev/vda4` | remainder | `/srv` | `/srv` | Shared service data |

How the boot chain moves, stage by stage:

| After stage | GRUB in the MBR comes from | `grub.cfg` is read from | Boots by default |
|---|---|---|---|
| 1 | Debian | partition 1 | Debian |
| 2 | Debian | partition 1 | Debian (Source Mage is a menu entry) |
| 3 | Source Mage | partition 2 | Source Mage |
| 4 | Source Mage | partition 2 | Source Mage (the fallback is a menu entry) |

Why do it this way:

- Most providers have no Source Mage image, and not all of them let you boot a custom ISO. Their own template always installs.
- The stepping stone is a safety net. Until Source Mage boots, the provider's system is still the default.
- A second root on the same disk is a fallback that boots in seconds, with the data on `/srv` intact.

## 2. Before you start

Run these on the provider's system once it is up, and keep the output:

```bash
systemd-detect-virt            # must print kvm, xen, vmware ... — not lxc or openvz
[ -d /sys/firmware/efi ] && echo UEFI || echo BIOS
lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS
ip -4 addr show scope global   # address, prefix, interface name
ip route show default          # gateway
cat /etc/resolv.conf           # DNS servers
grep -o -w -E 'avx2|bmi1|bmi2|fma|f16c|movbe|adx' /proc/cpuinfo | sort -u | tr '\n' ' '; echo
```

- **Full virtualisation is mandatory.** You will boot your own kernel from the disk, which container-based VPS products (OpenVZ, LXC) do not allow.
- **Console access.** The provider's VNC, noVNC or serial console is the only way to see the GRUB menu and to recover from a kernel that does not boot; SSH only exists after a successful boot. Also find out where the provider keeps its rescue mode.
- **Boot mode.** This document assumes BIOS with an MBR partition table, the common case on VPS. UEFI differences are summarised at the end of Stage 1.
- **CPU flags.** Needed in Stage 4: a prebuilt Source Mage only runs on a CPU that supports the instruction set it was compiled for.
- **Conventions.** Commands run as root. Addresses are from the documentation ranges (`192.0.2.x`), the interface is `ens3`, the hostname `vps.example.org`.
- **Time.** Stage 2 compiles a toolchain and a kernel on the VPS, which takes hours on a small instance. If you already have a built Source Mage tree, see the shortcut at the start of Stage 2.

## 3. Stage 1: partition and install the stepping stone

Any Linux the provider offers will serve; only `mount`, `tar` and a GRUB are needed from it. Debian is used here because that is what the provider supplied.

In the installer's manual partitioning, set the table up like this:

| # | Size | Type | Filesystem | Mount point in the installer |
|---|---|---|---|---|
| 1 | 100 GiB | primary | ext4 | `/` |
| 2 | 100 GiB | primary | ext4, or leave unformatted | none ("do not use") |
| 3 | 16 GiB | primary | swap | swap |
| 4 | Remainder | primary | ext4 | `/srv` |

Install GRUB to the master boot record of the whole disk (`/dev/vda`), not to a partition.

The same layout from a rescue system, for reference or if the installer is not available:

```bash
parted -s /dev/vda -- \
  mklabel msdos \
  mkpart primary ext4       1MiB   100GiB \
  mkpart primary ext4       100GiB 200GiB \
  mkpart primary linux-swap 200GiB 216GiB \
  mkpart primary ext4       216GiB 100%

mkfs.ext4 -L pivot1     /dev/vda1
mkfs.ext4 -L sourcemage /dev/vda2
mkswap     -L swap      /dev/vda3
mkfs.ext4 -L srv        /dev/vda4
```

- Partition 1 starts at 1 MiB so that sectors 1 to 2047 stay free: on a BIOS system GRUB embeds its core image in that gap.
- An MBR partition table allows exactly four primary partitions, and this layout uses all of them. Resizing later means moving partitions, so choose the sizes now. Source Mage compiles everything on the box, so each root carries its own sources, build trees and installed files; that is what the 100 GiB are for.
- If the provider only offers templates that auto-partition the whole disk, install Debian by hand from the rescue system (`debootstrap`) or from a custom ISO. That is outside this document.

**UEFI hosts.** The disk needs a GPT label and an EFI system partition (FAT32) besides the four data partitions; GPT has no four-primary limit, so the layout survives. Source Mage's `grub2` is then cast for the `x86_64-efi` platform (the spell asks; the official guide uses `cast -r grub2 efibootmgr`), the ESP is mounted at `/boot/efi`, and the install command is `grub-install --bootloader-id=SMGL --recheck` instead of `grub-install /dev/vda`. The "takeover" of Stage 3 then consists of putting the `SMGL` entry first in the firmware's boot order (`efibootmgr -o ...`). Menu entries use `hd0,gpt1` to `hd0,gpt4`. Ask the provider whether custom boot entries survive a reboot; some panels reset them.

**Serial-only consoles.** If the panel offers no VGA screen, add `console=ttyS0,115200` to every kernel command line and a `ttyS0` line to `/etc/inittab` (next to the `tty1` ones), or you will be booting blind.

## 4. Stage 2: first pivot into partition 2

**Shortcut.** If you already have a built Source Mage tree (see 6.2), you can unpack that into `/mnt/smgl` instead of the official chroot image and continue at 4.3; only the per-machine files need attention. The full build below is the route that needs nothing but the VPS itself.

### 4.1 Unpack the Source Mage chroot image

This follows the official chroot install guide. Use the *test* image: the download page warns that the stable one is old and painful to upgrade from. Check that page for the current timestamp; the name below was current when this was written.

```bash
# On Debian, as root
apt update && apt install -y wget xz-utils ca-certificates

# Only if partition 2 was left unformatted in the installer:
mkfs.ext4 -L sourcemage /dev/vda2

mkdir -p /mnt/smgl
mount /dev/vda2 /mnt/smgl

cd /root
IMG=smgl-test-0.63-20251212_1200-basesystem-x86_64.tar.xz
wget "http://download.sourcemage.org/image/official/test/$IMG"{,.sha512,.sig}
sha512sum -c "$IMG.sha512"
gpg --verify "$IMG.sig"        # needs the project's signing key in your keyring

tar xJf "/root/$IMG" --xattrs-include='*.*' --numeric-owner -C /mnt/smgl
```

### 4.2 Enter the chroot

```bash
mount --bind /dev  /mnt/smgl/dev
mount --bind /sys  /mnt/smgl/sys
mount -t proc none /mnt/smgl/proc
mount -t devpts none /mnt/smgl/dev/pts

chroot /mnt/smgl
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
```

### 4.3 Base configuration

All of this happens inside the chroot.

```bash
passwd root                     # mandatory: the image ships without a root password
echo vps.example.org > /etc/hostname
```

`/etc/hosts`:

```
127.0.0.1	localhost
127.0.1.1	vps.example.org
::1		localhost
```

`/etc/network/interfaces`, with the values recorded in section 2 (DNS servers go in `/etc/resolv.conf`, which the image already fills with public resolvers):

```
auto lo
iface lo inet loopback

auto ens3
iface ens3 inet static
    address 192.0.2.10/24
    gateway 192.0.2.1
```

`/etc/fstab` — keep the four virtual-filesystem lines that are already in the file, because Source Mage's boot scripts mount them from here:

```
proc       /proc          proc    defaults         0 0
sysfs      /sys           sysfs   defaults         0 0
devpts     /dev/pts       devpts  gid=5,mode=620   0 0
tmpfs      /dev/shm       tmpfs   defaults         0 0

/dev/vda2  /              ext4    defaults,noatime  0 1
/dev/vda3  none           swap    sw               0 0
/dev/vda4  /srv           ext4    defaults,noatime  0 2
/dev/vda1  /mnt/fallback  ext4    noauto,noatime   0 2
```

### 4.4 Sorcery, toolchain, kernel, bootloader, sshd

```bash
sorcery update
scribe update && cast smgl-archspecs
sorcery                        # menu, Options: set the processor architecture before casting
```

Pick an architecture the VPS CPU supports. Avoid `native-*` if this root might later be copied to another machine.

```bash
cast -c binutils gcc gettext glibc   # rebuild the toolchain for the chosen architecture
cast -c elfutils
cast -r linux                        # the kernel
cast -c grub2                        # answer i386-pc on a BIOS VPS
cast openssh
```

Then check that the boot runlevel is the headless one and that sshd is in it:

```bash
grep DEFAULT_RUNLEVEL /etc/sysconfig/init     # wants to be 3
ls /etc/init.d/runlevels/%3/sshd              # the spell's init script, enabled
```

**Kernel checklist.** No initramfs is built by default, so the kernel must be able to reach the root filesystem on its own. After `cast -r linux`, every line of this must end in `=y`:

```bash
grep -E '^CONFIG_(PCI|VIRTIO|VIRTIO_PCI|VIRTIO_BLK|SCSI_VIRTIO|EXT4_FS|DEVTMPFS|DEVTMPFS_MOUNT|VGA_CONSOLE|SERIAL_8250_CONSOLE)=' /boot/config-*
```

- Only what is needed to *reach* the root has to be built in: the virtio transport, the disk driver, the root filesystem and devtmpfs. Everything else, networking included, can be modules, because they are loaded from the root filesystem after it is mounted.
- `VIRTIO_BLK` covers disks that appear as `/dev/vda`; `SCSI_VIRTIO` covers virtio-scsi disks, which appear as `/dev/sda`. Include whichever the provider uses; the first block in section 2 shows it under `lsblk`.
- Debian's kernel config is a ready-made list of what this VPS needs. It is kept in 6.1.
- Alternative: cast `dracut` (or enable the `linux-initramfs` dependency) and the kernel spell builds `/boot/initrd.img-<version>`; the drivers may then be modules, and the menu entries below need an `initrd` line.
- If the kernel spell asks to update the bootloader, saying yes only writes `/boot/grub/grub.cfg` inside the chroot. It does not touch the MBR.

Do **not** run `grub-install` yet. Debian's GRUB stays in charge until Source Mage has booted once.

### 4.5 Leave the chroot

```bash
exit
umount /mnt/smgl/dev/pts /mnt/smgl/dev /mnt/smgl/sys /mnt/smgl/proc
ls /mnt/smgl/boot/vmlinuz-*          # note the version; partition 2 stays mounted for now
```

### 4.6 A boot entry in Debian's GRUB

Source Mage kernels are installed as `/boot/vmlinuz-<version>`, next to `config-<version>` and `System.map-<version>`. Add this to `/etc/grub.d/40_custom` on Debian, below the `exec tail` line, which must stay:

```
menuentry 'Source Mage (vda2)' {
	insmod ext2
	set root='hd0,msdos2'
	linux	/boot/vmlinuz-7.3.8 root=/dev/vda2 ro
}
```

```bash
update-grub                                # Debian's grub-mkconfig -o /boot/grub/grub.cfg
umount /mnt/smgl
grub-reboot 'Source Mage (vda2)'           # boot it once; Debian stays the default
reboot
```

- `root=/dev/vda2`, not `root=UUID=...`: without an initramfs the kernel cannot resolve a UUID. `root=PARTUUID=...` also works.
- There is no `initrd` line unless one was built in 4.4.
- `insmod ext2` handles ext2, ext3 and ext4. Use `insmod xfs` or `insmod btrfs` for those filesystems.
- `hd0,msdos2` means first disk, partition 2, whether Linux calls it `/dev/vda` or `/dev/sda`.
- `grub-reboot` sets GRUB's one-shot `next_entry`. If Source Mage does not come up, a reboot from the panel lands back in Debian. To make Source Mage the permanent default instead, put `GRUB_DEFAULT='Source Mage (vda2)'` in `/etc/default/grub` and run `update-grub` again.
- If Debian has `os-prober` installed, `update-grub` may add a second, auto-detected entry for Source Mage. That is harmless; the manual entry is the one named above.

### 4.7 First boot

Watch the console: Debian's menu, the Source Mage entry, kernel messages, a login prompt. Then:

```bash
findmnt /                               # /dev/vda2
findmnt /srv                            # /dev/vda4
ip -4 addr show scope global
ping -c3 sourceforge.net
```

The official guide's post-install steps apply now: `sorcery update`, `scribe update`, and optionally `sorcery rebuild` to recompile everything installed in the image for the VPS CPU. The rebuild is slow on a VPS and can wait.

## 5. Stage 3: hostile takeover of GRUB

The "hostile takeover" is installing Source Mage's own GRUB over Debian's. Until now the boot chain ran through partition 1 (Debian's GRUB in the MBR, Debian's `grub.cfg`); after it, partition 2 is all that is needed to boot. Debian is reduced to a menu entry.

All of this runs on the booted Source Mage.

1. Keep a way back into Debian. Add to `/etc/grub.d/40_custom`, below the `exec tail` line:

   ```
   menuentry 'Debian GNU/Linux (vda1)' {
   	insmod ext2
   	set root='hd0,msdos1'
   	linux	/vmlinuz root=UUID=11111111-2222-3333-4444-555555555555 ro quiet
   	initrd	/initrd.img
   }
   ```

   Replace the UUID with the output of `blkid -s UUID -o value /dev/vda1`. `/vmlinuz` and `/initrd.img` are the symlinks Debian keeps at the top of its root filesystem; they follow its newest kernel.

2. Stop the auto-detection of other systems, which would list the Debian partition again on its own. Add a line to `/etc/default/grub`:

   ```
   GRUB_DISABLE_OS_PROBER=true
   ```

3. Generate the menu and install:

   ```bash
   grub-mkconfig -o /boot/grub/grub.cfg
   grub-install /dev/vda
   ```

   `grub-install` should end with `Installation finished. No error reported.`

4. Reboot. The menu now lists Source Mage's own kernels first and Debian as the extra entry. That menu comes from partition 2, which is the proof that the takeover worked.

Keep the Debian entry until Stage 4 is finished.

## 6. Stage 4: second pivot, the fallback

Goal: partition 1 becomes a second, independent Source Mage root. If the primary is broken, the fallback boots, mounts the same `/srv` and carries on.

### 6.1 Empty partition 1

```bash
mkdir -p /mnt/pivot1
mount /dev/vda1 /mnt/pivot1
findmnt -R /mnt/pivot1
```

The last command must show exactly one filesystem:

```
TARGET       SOURCE      FSTYPE  OPTIONS
/mnt/pivot1  /dev/vda1   ext4    rw,relatime
```

If rows for `/mnt/pivot1/dev`, `/mnt/pivot1/proc` or similar appear underneath, unmount those first.

Keep what is worth keeping from Debian before it goes:

```bash
mkdir /root/debian-leftovers
cp /mnt/pivot1/boot/config-* /mnt/pivot1/etc/network/interfaces /root/debian-leftovers/
```

⚠ **Option 1: delete Debian's files in place.** The filesystem and its UUID survive.

```bash
rm -rf /mnt/pivot1/{*,.[!.]*,..?*}
```

- Run it only after the `findmnt` check above. With a bind-mounted `/proc` or `/dev` left underneath, `rm -rf` walks straight into the running system's device nodes and kernel interfaces.
- The brace pattern also removes dotfiles at the top level, which a plain `/mnt/pivot1/*` leaves behind.
- `lost+found` goes too; `fsck` recreates it.

⚠ **Option 2: start from an empty filesystem.** It cannot walk into other mounts.

```bash
umount /mnt/pivot1
mkfs.ext4 -L fallback /dev/vda1
mount /dev/vda1 /mnt/pivot1
```

The filesystem gets a new UUID, so anything addressing partition 1 by UUID has to be updated. In this document that is only the Debian menu entry, which disappears in 6.4.

### 6.2 Get a prebuilt Source Mage

"Precompiled" means a complete Source Mage root that was built elsewhere, so that nothing has to be compiled on the VPS a second time. Two sources:

**A. Built on another machine** (for instance in a chroot on a workstation). Package it like the official chroot images, which are the same thing — a tarball of a live system:

```bash
TARBALL="smgl-vps-$(date +%Y%m%d).tar.xz"
tar --numeric-owner --xattrs --xattrs-include='*.*' --one-file-system -C /mnt/smgl -cf - . \
  | xz -T0 -6 > "$TARBALL"
sha512sum "$TARBALL" > "$TARBALL.sha512"
scp "$TARBALL" "$TARBALL.sha512" root@192.0.2.10:/root/
```

`--one-file-system` leaves out everything that is a separate mount in the tree (`/dev`, `/proc`, `/sys`, `/run`, and any separate `/srv` or `/boot`): the directories are kept, their contents are not. Add `--exclude=./var/cache/sorcery --exclude=./root/.cache` to shrink the archive. For a large image over an unreliable link, `rsync -P --partial` resumes where `scp` does not.

Such a tree boots on the VPS only if:

- it is x86_64, like the VPS;
- `ARCHITECTURE` in `/etc/sorcery/local/config` (the `sorcery` menu sets it too) is no newer than the VPS CPU. A tree built for a newer micro-architecture dies with `Illegal instruction` sooner or later;
- `/boot` contains a kernel that passes the checklist in 4.4.

Hostname, `/etc/fstab`, the IP address, SSH host keys and the GRUB config all come from the build machine. They are fixed in 6.3.

**B. A clone of partition 2**, made on the VPS itself. Stop databases and other heavy writers first.

```bash
tar --numeric-owner --xattrs --xattrs-include='*.*' --one-file-system -C / -cf - . \
  | tar --numeric-owner --xattrs --xattrs-include='*.*' -C /mnt/pivot1 -xf -
```

A clone carries the primary's hostname, SSH host keys and Sorcery state. For a standby root that only ever runs when the primary cannot, that is usually what you want: it comes up as the same machine. It is only as good as the primary was at the moment of the copy.

Unpack method A, on the VPS:

```bash
cd /root
sha512sum -c smgl-vps-YYYYMMDD.tar.xz.sha512
tar xJf smgl-vps-YYYYMMDD.tar.xz --xattrs-include='*.*' --numeric-owner -C /mnt/pivot1
```

### 6.3 Install it and adapt it to partition 1

```bash
mount --bind /dev  /mnt/pivot1/dev
mount --bind /sys  /mnt/pivot1/sys
mount -t proc none /mnt/pivot1/proc
chroot /mnt/pivot1
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
```

Inside the chroot:

- `passwd root`
- `/etc/fstab`: the same virtual-filesystem lines, and the real ones swapped around:

  ```
  /dev/vda1  /              ext4    defaults,noatime  0 1
  /dev/vda2  /mnt/primary   ext4    noauto,noatime    0 2
  /dev/vda3  none           swap    sw               0 0
  /dev/vda4  /srv           ext4    defaults,noatime  0 2
  ```

- `/etc/hostname` and `/etc/hosts`: for instance `vps-fallback.example.org`, so the prompt tells you which root you are on.
- `/etc/network/interfaces`: the same address as the primary. Only one of the two ever runs.
- sshd: `ls /etc/init.d/runlevels/%3/sshd` must exist. If the tree came from another machine, give it its own host keys: `rm -f /etc/ssh/ssh_host_* && ssh-keygen -A`.
- The kernel: `ls /boot/vmlinuz-*`, and run the `grep` from 4.4 against this root's `/boot/config-*`.
- If the tree came from another machine, run a few binaries (`gcc --version`, `openssl version`, ...). `Illegal instruction` here means the architecture is too new for the VPS, and the tree has to be rebuilt.
- Prepare the fallback to serve as the *only* system if it ever has to. Add the primary's entry to its `/etc/grub.d/40_custom`, below the `exec tail` line, with the primary's kernel version:

  ```
  menuentry 'Source Mage primary (vda2)' {
  	insmod ext2
  	set root='hd0,msdos2'
  	linux	/boot/vmlinuz-7.3.8 root=/dev/vda2 ro
  }
  ```

Leave the chroot:

```bash
exit
umount /mnt/pivot1/dev /mnt/pivot1/sys /mnt/pivot1/proc
ls /mnt/pivot1/boot/vmlinuz-*          # the fallback's kernel version, needed next
umount /mnt/pivot1
```

### 6.4 Add the fallback to the menu

The menu lives on partition 2, because that is where GRUB reads its configuration from. On the primary, replace the Debian entry in `/etc/grub.d/40_custom` with the fallback, using the version just noted:

```
menuentry 'Source Mage fallback (vda1)' {
	insmod ext2
	set root='hd0,msdos1'
	linux	/boot/vmlinuz-7.3.8 root=/dev/vda1 ro
}
```

```bash
grub-mkconfig -o /boot/grub/grub.cfg
```

This entry is not maintained automatically. `grub-mkconfig` only lists the kernels in its *own* `/boot`, so whenever a new kernel is cast on the fallback, the entry has to be updated by hand.

### 6.5 Test it

```bash
grub-editenv /boot/grub/grubenv set 'next_entry=Source Mage fallback (vda1)'
reboot
```

On the fallback, verify, then give it a menu of its own:

```bash
findmnt /                               # /dev/vda1
findmnt /srv                            # /dev/vda4
ip -4 addr show scope global
grub-mkconfig -o /boot/grub/grub.cfg    # ready for the day GRUB has to move here
reboot                                  # back to the primary: next_entry is one-shot
```

The fallback does not own the bootloader, but keep `grub2` cast on it, at the same version as on the primary. Its `/boot/grub` is what makes recovery possible when partition 2 is the broken one (section 9).

## 7. Living with two roots

The result is one VPS that dual-boots two Source Mage installs. The price is compiling everything twice; the payoff is a spare root that boots in seconds with `/srv` intact.

- **What is shared:** partition 4 at `/srv`, and the swap. Everything else — `/etc`, `/var`, `/home`, `/usr` — exists twice.
- **State outside `/srv` is not shared.** A database under `/var/lib`, mail under `/var/spool`, container storage: all of it is gone when the fallback boots. Decide per service whether its state moves under `/srv` (with a symlink from the original location) or is simply accepted as lost.
- **Keep the two roots compatible.** Both must be able to read what is on `/srv`. For a database that means the same major version, so update both from the same grimoire state rather than one today and the other next month.
- **Two roots, two updates.** Every `sorcery rebuild` or upgrade is done twice. Ways to cut that down: distcc or icecream to a machine at home; or Sorcery's package cache — with archiving on, built spells are kept in `/var/cache/sorcery`, and a cache shared through `/srv` would let the second root install from cache instead of recompiling. Both roots run on the same CPU, so one cache suits both. The cache idea was not tested here.
- **Configuration drift.** `/etc` is not shared. Keep configurations in a git repository, or sync a whitelist with `rsync`.
- **Which root is this?** `findmnt -no SOURCE /` prints `/dev/vda2` on the primary and `/dev/vda1` on the fallback; different hostnames make it visible in the prompt.

## 8. Idea: automatic fallback on a failed boot

A script that, when a boot fails, tells GRUB to start the other partition next time. This is not built yet: what follows is a design sketch for it, and **it has not been tested**.

**Design: arm early, disarm late.**

1. Early in every boot, as soon as the root filesystem is writable, set `next_entry` in GRUB's environment to the *other* root. Meaning: "if this boot does not finish, the next one goes to the other side."
2. Late in the boot, after a health check has passed, remove `next_entry` again.

If the boot fails anywhere between the two, the variable stays set and the next reboot starts the other root, where the same two scripts run with the roles swapped.

**What it relies on.**

- The `grub.cfg` generated by `grub-mkconfig` honours `next_entry` (the standard block at the top of the file); the menu still appears, with the other root preselected, so you can override it at the console.
- `grubenv` sits on a filesystem GRUB can write, ext4 for instance.
- Both roots are entries in the *same* `grub.cfg`, the one on partition 2, with exactly the titles used in the scripts.
- `grub-editenv FILENAME set NAME=VALUE` is the command; on this GRUB the file name is not optional.

**One trap.** GRUB reads only one `grubenv`: the one on the partition that owns it, partition 2. When the *fallback* is running, its own `/boot/grub/grubenv` is ignored, so the scripts have to edit partition 2's copy through `/mnt/primary` (the `noauto` entry from 6.3).

`/etc/init.d/runlevels/%S/grub-fallback-arm`:

```bash
#!/bin/bash
# Arm the fallback: if this boot never completes, the next one boots OTHER.
OTHER='Source Mage fallback (vda1)'      # on the fallback root: 'Source Mage primary (vda2)'

RUNLEVEL=S
NEEDS='+local_fs'
. /etc/init.d/smgl_init

start() {
  local env=/boot/grub/grubenv
  if [ "$(findmnt -no SOURCE /)" != /dev/vda2 ]; then
    mkdir -p /mnt/primary
    mount /mnt/primary 2>/dev/null || return 1
    env=/mnt/primary/boot/grub/grubenv
  fi
  grub-editenv "$env" set "next_entry=$OTHER" && evaluate_retval
}
stop() { true; }
```

`/etc/init.d/runlevels/%3/grub-fallback-disarm`:

```bash
#!/bin/bash
# Disarm the fallback once this boot has proved itself.
RUNLEVEL=3
NEEDS='+network +remote_fs sshd'
. /etc/init.d/smgl_init

healthy() {
  ss -ltn | grep -q ':22 ' || return 1                        # sshd is listening
  # curl -fsS -m 5 http://127.0.0.1/ >/dev/null || return 1   # a service under /srv answers
}

start() {
  local waited=0 env=/boot/grub/grubenv
  until healthy; do
    ((waited += 5))
    if ((waited >= 180)); then print_status failure; return 1; fi
    sleep 5
  done
  if [ "$(findmnt -no SOURCE /)" != /dev/vda2 ]; then
    mkdir -p /mnt/primary
    mount /mnt/primary 2>/dev/null || return 1
    env=/mnt/primary/boot/grub/grubenv
  fi
  grub-editenv "$env" unset next_entry && evaluate_retval
}
stop() { true; }
```

`chmod 755` both. They follow the conventions of the spell-shipped scripts in the same directories: `RUNLEVEL` and `NEEDS` at the top, `smgl_init` sourced, then `start` and `stop`. The `%S` one runs after local filesystems are mounted; the `%3` one runs after sshd has been started and then waits for the health check. Neither is marked essential, so a failure is logged and the boot goes on.

Check without rebooting:

```bash
/etc/init.d/runlevels/%S/grub-fallback-arm start
grub-editenv /boot/grub/grubenv list          # next_entry=...
/etc/init.d/runlevels/%3/grub-fallback-disarm start
grub-editenv /boot/grub/grubenv list          # empty again
```

**Limits.**

- Something has to trigger the reboot. A kernel panic can be made to: add `panic=10` to the kernel command line (`GRUB_CMDLINE_LINUX` in `/etc/default/grub`, then `grub-mkconfig`). A system that merely hangs needs a watchdog the VPS actually exposes; otherwise it is a press on "reboot" in the panel.
- A kernel that fails before `init` runs never arms anything. Covering that needs the bookkeeping on GRUB's side instead — a "boot not yet confirmed" variable written by `grub.cfg` and cleared by the healthy system.

## 9. Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Console goes dark after "Loading Linux …" | Kernel cannot reach the root disk: virtio or ext4 built as modules, or the wrong disk driver | Reboot, choose Debian (or the other root), `cast -r linux` and re-check 4.4 |
| Boots, but no network | Interface name differs from `/etc/network/interfaces`, or the network spell is not enabled | `ip link` for the real name; `ls /etc/init.d/runlevels/%3/network` |
| Logins refused at the console | No root password was set in the chroot | Boot the other root, chroot in, `passwd root` |
| `error: file not found` for the fallback's kernel | New kernel cast on the fallback, menu entry not updated | Update `/etc/grub.d/40_custom` on the primary, `grub-mkconfig` |
| `Illegal instruction` shortly after installing a prebuilt tree | Built for a newer CPU than the VPS has | Rebuild with an older `ARCHITECTURE` |
| `grub rescue>` prompt at boot | GRUB cannot read partition 2, where its modules and configuration live | See below |

At the `grub rescue>` prompt, point GRUB at the fallback's `/boot/grub`, which is why `grub2` must stay cast there:

```
set root=(hd0,msdos1)
set prefix=($root)/boot/grub
insmod normal
normal
```

The fallback's own menu appears (the one generated in 6.5). Once booted into the fallback, `grub-install /dev/vda` moves the bootloader there, and the roles of the two roots are swapped until the broken one is repaired.

## 10. What was checked, and where

The procedure in this guide was performed on a live VPS; the table records what each part of the written guide was cross-checked against while it was documented.

| What | Checked against |
|---|---|
| Image name, URL, and the format of the `.sha512` and `.sig` sidecar files | Directory listing of `download.sourcemage.org/image/official/test/` |
| Chroot steps: bind mounts, `passwd root`, toolchain rebuild order, `cast -c elfutils`, `cast -r linux`, `cast -c grub2`, `grub-mkconfig`, `grub-install`, post-install advice | The official chroot install guide |
| Kernel file names and symlinks in `/boot`; optional initramfs through `dracut` or `linux-initramfs`; the kernel spell writing `grub.cfg` when asked | The `linux` spell's `INSTALL`, `FINAL` and `UPDATE_BOOTLOADER` |
| `grub2` spell: platform question; running `grub-mkconfig` and `grub-install` by hand | The `grub2` spell's `CONFIGURE` and `FINAL` |
| `next_entry` handling in generated configurations; `grub-editenv FILENAME set NAME=VALUE` | `/etc/grub.d/00_header` and `grub-editenv --help`, GRUB 2.14 |
| `fstab` layout with its virtual-filesystem lines, `interfaces` syntax, `/etc/sysconfig/init`, runlevel directories, init-script conventions | A locally built Source Mage tree |
| A kernel config with virtio and ext4 built in boots a KVM guest | `grep` over that tree's `/boot/config-*` |
| The Debian side: installer partitioning, `update-grub`, `grub-reboot`, the `/vmlinuz` and `/initrd.img` symlinks | Standard Debian behaviour; not re-verified |

The local tree checked reports itself as OscillateOS 3.7, a fork of Source Mage, with `grub2` 2.14, `linux` 7.3.8, `ifupdown` 0.8.45 and `openssh` 10.6p2. A stock Source Mage chroot image may differ in details.

Sources:

- [Source Mage: chroot install guide](https://sourcemage.org/Install/Chroot)
- [Source Mage: download page](https://sourcemage.org/Download)
- [Source Mage: introduction and terminology](https://sourcemage.org/Intro)
