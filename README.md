# geforce-dynbar1-p2p: GPU peer-to-peer for memory-modded GeForce GPUs

NVIDIA's open GPU kernel modules 620.73.04 with a patch series that lets two memory-modded GeForce GPUs copy directly
into each other's memory over PCIe (peer-to-peer, P2P). It builds on the P2P patches of tinygrad, aikitoria, Duanyll
and dingiv (Credits).

The stock driver reports no peer access for most GeForce cards, so CUDA, NCCL and vLLM stage every GPU-to-GPU copy
through host memory. With these modules the copies go card to card.

Verified with the integrity test on the GA102 cards RTX 3080 (10, 12 and 20 GB), 3080 Ti, 3090 and 3090 Ti, on the
maintainers' machines and in compatibility reports (Tested on). For the other chips:

- Other GA102 cards get P2P by default but are untested.
- Turing, the other Ampere chips and Ada are opt-in: you run the integrity test on your pair, then turn P2P on per card
  (Opt-in for other chips). Of these, GA106 and GA104 (both RTX 3060 12 GB) have passing reports, also paired with
  each other through a chip shim (Verdicts).

This is the 620.73.04 version. The last 615.71.09 version is commit
[`b226eb0c`](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/tree/b226eb0cb299f1f8df6768789f7b89296b19175d) in
this history (`git checkout b226eb0c`); the compatibility reports below ran on it, except the two rows that name
620.73.04.

Formerly `3080-20g-p2p`; GitHub redirects the old links.

## Disclaimer

**Use at your own risk.** This project is provided as is, without warranty of any kind, under NVIDIA's dual MIT/GPLv2
licence (see `COPYING`). I am not responsible or liable for any damage, data loss, hardware
failure, instability, downtime or voided warranty that results from using it. This is an experimental kernel driver
patch: it can hang the machine or corrupt memory.

## Tested on

- Two memory-modded RTX 3080 20GB, `10de:2206`, subsystem `10de:146d`, vBIOS `94.02.27.00.14`
- X99 board with one Xeon E5-2696 v4; each card on its own CPU root port, no PCIe switch
- `intel_iommu=on iommu=pt`, ACS left on
- Linux kernel 7.0.14 (Proxmox), NVIDIA driver userspace 615.71.09

If you tried it on other cards or another platform, please file a
[compatibility report](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/new?template=compatibility-report.md)
with the report file of `p2p-check.sh --integrity`.

### Compatibility reports

From the issues of the original repository (`noon-at-cgn/geforce-dynbar1-p2p`, linked as `#N`) and of this one
(linked as `#N here`). The report files are not copied into this repository. **PASS** is the integrity test (264
cases, every byte compared); the speeds are its copies one way A -> B / B -> A and both ways.

| Cards | Board, CPU | Slots and links | Kernel | Result | Report |
|---|---|---|---|---|---|
| 2x RTX 3080 20GB (memory-modded), `10de:2206`, vBIOS `94.02.27.00.14` | ASUS ROG Zenith Extreme (X399), Threadripper 1920X | one card per die's root complex, PCIe 3.0 x16 | 6.14.11-9-pve | setup check clean, integrity test not run; `p2pBandwidthLatencyTest` 10.30 / 10.00 GB/s, 21.7 both ways | [#1](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/1) |
| 2x RTX 3080 Ti 20GB (OEM), `10de:2205`, subsystem `10de:151e`, vBIOS `94.02.5A.00.02` | X99, Xeon E5-2686 v4 | own CPU root port each, PCIe 3.0 x16 | 7.0.0-42 | **PASS**: 10.27 / 10.27 / 19.36 GB/s | [#2](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/2) |
| 4x RTX 3080 20GB (memory-modded), `10de:2206`, subsystem `10de:146d`, vBIOS `94.02.27.00.14` | ASRock X399 Taichi, Threadripper 2950X | own CPU root port each, two per die; PCIe 3.0 x8 and x16 | 6.12.115 | **PASS** (both pairs on one die): 6.60 / 6.59 / 12.85 GB/s; pairs across the dies not tested | [#3](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/3) |
| RTX 3080 Ti `10de:2208` (`94.02.71.40.14`) + RTX 3090 `10de:2204` (`94.02.59.00.D6`) | Huananzhi X99-QD3, Xeon E5-2696 v4 | CPU root ports; the 3080 Ti over OCuLink at PCIe 3.0 x4, the 3090 at x16 | 7.0.0-43 | **PASS**: 3.29 / 2.84 / 3.46 GB/s; NCCL faster through host memory on this x4 link | [#4](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/4) |
| 2x RTX 3090 `10de:2204` (`94.02.59.00.6F`, `94.02.26.40.72`) | Huananzhi X99-F8, Xeon E5-2690 v4 | own CPU root port each, PCIe 3.0 x16 | 7.0.0-42 | **PASS**: 10.27 / 10.27 / 19.64 GB/s | [#5](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/5) |
| 3x RTX 3080 20GB (memory-modded), vBIOS `94.02.27.00.14` | JGINYUE X99-8D3/2.5G, 2x Xeon E5-2698B v3 | two on socket 0 (PCIe 3.0 x8 and x16), one on socket 1 | 6.1.0-54 | integrity result not posted; `p2pBandwidthLatencyTest` 6.59 / 5.21 GB/s, 10.30 both ways (the socket 0 pair) | [#6](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/6) |
| 8x RTX 3090 `10de:2204` | ASRock WRX80 Creator R2.0, Threadripper PRO 3945WX | CPU root ports; larger 64-bit windows per root bridge (`ResourceSizeForEachRb`) | 6.17.0-35 | **PASS**, all 28 pairs: 13.2-26.4 GB/s one way (mean 16.0), 30.7 both ways (mean) | [#7](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/7) |
| 2x RTX 3090 `10de:2204`, subsystem `1043:87af`, vBIOS `94.02.42.00.A9` | Supermicro H12SSL-i, EPYC 7F52 | CPU root ports of two root complexes, PCIe 4.0 x16 | 6.8.0-149 | **PASS**: 26.39 / 26.39 / 51.21 GB/s | [#8](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/8) |
| 2x RTX 3090 `10de:2204` (`94.02.42.C0.02`, `94.02.59.00.60`) | ASUS ROG STRIX Z590-A, Core i7-11700K | CPU root ports `00:01.0` and `00:01.2`, no switch | 7.0.0-43 | **FAIL**: copies and kernel writes byte-exact, kernel reads of the peer wrong: an Intel client CPU, refused since `e067c4a` ([below](#intel-client-cpus-no-peer-reads-between-root-ports)) | [#9](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/9) |
| RTX 3090 Ti `10de:2203` (`94.02.A0.00.41`) + RTX 3090 `10de:2204` (`94.02.42.00.F1`) | MSI PRO X870-P WIFI, Ryzen 7 9800X3D | the 3090 Ti in the CPU slot (PCIe 4.0 x16), the 3090 behind the chipset (PCIe 4.0 x4) | 7.0.0-44 | **PASS**: 2.24 (into the chipset card) / 6.42 / 4.35 GB/s; into the chipset card slower than through host memory (4.65 GB/s on the stock driver) | [#10](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/10) |
| 3x RTX 3090 `10de:2204`, subsystem `1458:403b`, vBIOS `94.02.42.40.34` | Supermicro H12SSL-i, EPYC 7302 | CPU root ports of two root complexes (one card on one, two on the other), PCIe 4.0 x16 | 7.0.0-44 | **PASS**, all 3 pairs: 26.37-26.39 GB/s one way, 51.12-51.22 both ways. In the integrity test, kernel peer loads between the two root complexes took about 5.4x as long as stores. In llama.cpp tensor split over NCCL (`NCCL_P2P_LEVEL=PHB`), `NCCL_P2P_READ_ENABLE=1` cut prompt speed by 45 % (two runs each); generation speed stayed the same. | [#1 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/1) |
| RTX 3070 `10de:2484` (GA104, `94.04.5E.00.01`) + Quadro RTX 4000 `10de:1eb1` (TU104GL, `90.04.62.00.05`) | Dell R730, 2x Xeon E5-2699 v3 | CPU root ports on two sockets (`SYS`) | 7.0.14-32-pve | no P2P pair: two generations (Ampere + Turing), which CUDA refuses (`cudaDeviceCanAccessPeer` 0 both ways); `TNS` in `nvidia-smi topo -p2p`, from the generations or the two Haswell-EP sockets (the report cannot tell). Driver stack clean: module and parameter checks PASS, no AER, DMAR or init failure; its one Xid 31 came from the reporter's own forced peer write. | [#2 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/2) |
| 4x RTX 3060 12 GB: three GA106 `10de:2504` (LHR), one GA104 `10de:2487` | ASUS PRIME B650-PLUS, Ryzen 5 9600 | all four behind one PEX8749 switch (PCIe 3.0) in the CPU's x16 slot, x8 each | 6.18.66-1-lts | **PASS**, the three GA106 pairs (opted in): 6.59 / 6.59 / 12.38-12.43 GB/s. The three GA104 + GA106 pairs not run: CUDA offers no peer access between two different chips (`cudaDeviceCanAccessPeer` 0 both ways), with no refusal from the driver ([below](#verdicts)). | [#3 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/3) |
| 3x RTX 3060 12 GB: one GA106 `10de:2504`, two GA104 `10de:2487` | Gigabyte X570 UD, Ryzen 5 3600 | the GA106 and one GA104 behind the X570 chipset (PCIe 4.0 x4 each), one GA104 in the CPU's x16 slot (PCIe 4.0) | 7.3.8 | **PASS on 620.73.04**, all 3 pairs (opted in), the two GA106 + GA104 pairs with the chip shim ([below](#verdicts)): 6.45 / 6.45 / 6.45 GB/s between the two chipset cards, 6.59 / 6.59 / 12.73 with the CPU-slot card. Later two GA104s in the chipset slots passed without the shim. NCCL used P2P on all three links only with the shim and `NCCL_P2P_LEVEL=PHB`: a 16 MiB all-reduce 9.71 -> 7.59 ms. A 35B model ran in vLLM pipeline parallel across all three. | [#3 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/3#issuecomment-7739457931) |
| 3x RTX 3090 `10de:2204`, subsystem `1458:403b` (the machine of #1 here) | Supermicro H12SSL-i, EPYC 7302 | CPU root ports of two root complexes, PCIe 4.0 x16 | 7.0.0-48 | **PASS on 620.73.04**, all 3 pairs: 51.21-51.26 GB/s both ways; also after a cold boot with the BAR1 resize running before the driver | [#4 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/pull/4) (the port to 620.73.04) |
| 3x RTX 3090 `10de:2204`: subsystem `1462:3881` (`94.02.42.00.2F`), two `3842:3987` (`94.02.26.48.15`) | Gigabyte X570 AORUS ULTRA, Ryzen 9 5900X | two on CPU root ports (PCIe 4.0 x8 each), one behind the X570 chipset (PCIe 4.0 x4) | 7.0.0-44 | **PASS on 615.71.09 and on 620.73.04**, all 3 pairs: 13.17 / 13.19 / 16.93 GB/s between the two x8 cards (615.71.09: 13.17 / 13.18 / 16.71), 6.60 / 6.60 / 12.76 with the chipset card (both versions) | this repository's maintainer (615.71.09 2026-11-30, 620.73.04 2026-12-10) |
| 2x RTX 3060 12 GB, GA104 `10de:2487` (`94.04.71.00.AD`) | MSI B550-A PRO, Ryzen 5 3600 | one behind the B550 chipset (PCIe 3.0 x4), one in the CPU's x16 slot (PCIe 4.0) | 7.3.8 | **PASS on 620.73.04** (opted in): 3.28 / 2.70 / 5.21 GB/s, the chipset link's limit; NCCL chose P2P by itself. HyperQwen (vLLM) tensor parallel 2, P2P against host memory: +19.6 % tokens/s at 96 clients ([syv-ai/HyperQwen#575](https://github.com/syv-ai/HyperQwen/issues/575)) | [#5 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/5) |
| 4x RTX 2080 Ti 22 GB (TU102, memory-modded, `10de:1e04`: 2x `7377:0000` `90.02.42.00.fe`, `1458:37c4` `90.02.30.00.81`, `10de:1e04` `90.02.33.00.35`) | Broadwell-EP X99, Xeon E5-2699 v4 | two PLX PEX 8747 (`10b5:8747`) switches on CPU root ports `00:02.0` and `00:03.0` (PCIe 3.0 x16, ACS off); NVLink NV2 bridges on `05<->06` and `09<->0a`; 32 GiB BAR1 via [michaljj/geforce-bar1-resize](https://github.com/michaljj/geforce-bar1-resize) (`gbr_layout` `allow_boot_vga=1` + sibling `.2` `xhci_hcd` unbind) + `turing_unlock` 2.0.0 | 7.0.0-48-generic | **PASS on 620.73.04** (opted in, all 6/6 pairs, 1.13 TiB copied, 0 mismatches, 0 Xid/AER): NVLink pairs **47.06 / 47.06 / 94.13 GB/s** (216/216); cross-PEX PHB pairs **10.29 / 10.29 / 18.90 GB/s** (216/216 & 192/192); `turing_unlock` FP16 TC intact (~77 TFLOPS/card). Strata `TP=4` NemoChonk-95B (`NcTpAllReduce` 1-hop/2-hop P2P): T=1 AllReduce 20.2 -> 12.7 us (-37%), Base decode +7.5-8.0% (144.6 -> 155.4 tok/s), Prod MTP+Lookup up to 243.1 tok/s | michaljj fork (2026-12-23) |

## Which chips

To see every NVIDIA card and the verdict for each pair, run this (no root needed):

```sh
contrib/p2p-check.sh --pairs
```

The scripts tell the chip from the card's PCI device id and cross-check the architecture with nvidia-smi. NVIDIA gives
each chip a block of ids; the table is in `contrib/chips.sh`, checked against the PCI ID database.

| Chip | Cards, for example | P2P with this driver |
|---|---|---|
| GA102: RTX 3080 10 GB and 20 GB (`10de:2206`), RTX 3080 12 GB (`220a`), RTX 3080 Ti (`2208`), RTX 3080 Ti 20GB (`2205`), RTX 3090 (`2204`), RTX 3090 Ti (`2203`) | the cards of Tested on, of the compatibility reports above and of the [P2P guide](https://github.com/Cinderella-Man/how-to-enable-p2p-on-nvidia-gpus)'s test rigs | **verified**, on by default |
| GA102: every other card | RTX 3080 LHR (`2216`), RTX A4500-A6000, A10, A40 | on by default, untested: run the integrity test once and please report |
| TU102, TU104, TU106, TU116, TU117 | RTX 20 series, GTX 16 series, Quadro RTX, T4 | opt-in, untested |
| GA103, GA104, GA106, GA107 | RTX 3050-3070 Ti, RTX A2000, A4000 | opt-in; GA106 and GA104 (RTX 3060 12 GB) passed in reports ([#3 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/3), [#5 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/5)), GA106 + GA104 with the chip shim ([Verdicts](#verdicts)); GA103 and GA107 untested |
| AD102, AD103, AD104, AD106, AD107 | RTX 40 series, RTX 6000 Ada, L4, L40 | opt-in, untested |
| GB202, GB203, GB205, GB206, GB207 | RTX 50 series, RTX PRO Blackwell | stock: NVIDIA's own driver offers BAR1 P2P; left as stock |
| GA100, GH100, GB100 and later datacenter chips | A100, H100, B200 | not a target of this patch |

A chip moves from opt-in to on by default (a driver change, in a later release) once passing compatibility reports
come in for it.

### Verdicts

`p2p-check.sh` reports one of these per pair:

| Verdict | Meaning |
|---|---|
| `verified (on, ...)` | Both cards are verified GA102 cards (above); P2P is on unless you turn it off. The card is verified, not your board: run `p2p-check.sh --integrity` once on it. |
| `on by default, untested (...)` | GA102 cards that are not verified yet. The driver turns P2P on, nobody has reported them yet: run `p2p-check.sh --integrity` once and please send a compatibility report. |
| `opted in (on, ...)` | Every card that is not GA102 has `RMDynBar1P2PEnable=1`; please send a compatibility report. |
| `untested (...): run p2p-check.sh --integrity ..., then enable with: p2p-enable.sh --yes <cards>` | An opt-in chip without the key, or a card with static BAR1 (the driver refuses the pair; see below). |
| `off (...)` | A card has `RMDynBar1P2PEnable` set to something other than 1. |
| `stock (...)` | GeForce Blackwell (see below). |
| `not supported (...)` | With the reason (see below). |

A card with static BAR1 shows as `untested`. geforce-bar1-resize sets `RMForceStaticBar1=0` by default
(`DRIVER_OPTION=auto`) only for cards it enlarges through `0x610`. A card that only needed a resize, or whose firmware
already gives it a large BAR1 (stock ReBAR Ampere and Ada), keeps static BAR1 until `driver_option=on` is set for it,
which dynamic BAR1 P2P needs. `p2p-enable.sh` sets it.

For GeForce Blackwell the verdict is `stock`. NVIDIA's own BAR1 P2P on GB20x maps all of VRAM (static BAR1). With
`RMForceStaticBar1=0` from geforce-bar1-resize that route is off, and the check says so (`driver_option=off` for the
card in geforce-bar1-resize keeps static BAR1). This reading of the stock rule comes from the driver source; untested
on Blackwell hardware.

On a GB20x card whose BAR1 can only equal its VRAM, such as the 16 GB RTX 50 cards, the driver does not turn static
BAR1 on by itself; it needs `RMForceStaticBar1=1`. With the 610 and 620 drivers the GPU can then fail to initialize
(`kbusEnableStaticBar1Mapping_TU102: Failed to create the static bar1 mapping`), because the mapping starts 512 MiB
into BAR1 and no longer fits. `RMIncreaseRsvdMemorySizeMB` shrinks it, at the cost of some VRAM. Without static BAR1
but with forced P2P keys (`ForceP2P`, `RMForceP2PType`), the stock driver reported peer access
(`cudaDeviceCanAccessPeer` 1) while the copies silently lost data. Both were reported by tronx2100 on an RTX 5060 Ti
16 GB (GB206) in [geforce-bar1-resize#4](https://github.com/noon-at-cgn/geforce-bar1-resize/issues/4), where
static-BAR1 P2P worked again with the key. The cause, the formula for the key's value and the geforce-bar1-resize
config: [driver-option.md](https://github.com/Cinderella-Man/geforce-bar1-resize/blob/main/docs/driver-option.md#static-bar1-on-a-card-whose-bar1-equals-vram).

`not supported` comes with the reason. Among them:

- The two cards are of different architectures (Turing, Ampere, Ada): CUDA itself (libcuda) offers no peer access
  between architectures, whatever the kernel driver says.
- BAR1 smaller than VRAM.
- A datacenter or unknown chip.

CUDA also refuses two different chips of one architecture, but `p2p-check.sh --pairs` does not catch them: with the
key set, such a pair shows as `opted in`, and the integrity test reports `NO_P2P` for it. In
[#3 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/3), three GA104 + GA106 pairs had `OK` in
`nvidia-smi topo -p2p` and no refusal from the driver, but `cudaDeviceCanAccessPeer` 0 both ways. The P2P guide has a
preload shim that makes CUDA see one chip
([`chipid-shim`, step T5](https://github.com/Cinderella-Man/how-to-enable-p2p-on-nvidia-gpus/blob/main/docs/procedure.md#t5-cuda-and-the-integrity-test)),
which you can try. In the guide it passed the integrity test with this driver on one Turing pair (TU104 + TU116), and
in a report here on two GA106 + GA104 pairs: three RTX 3060 12 GB on an X570, `P2P_CHIP_IMPL_MAP=0x170:0x6:0x4` (the
GA106 seen as a GA104), 264 of 264 cases on every pair ([#3 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/3#issuecomment-7739457931)). It has to be loaded into every CUDA
process, each NCCL rank included.

### Professional and datacenter GA102 boards

Professional and datacenter GA102 boards (RTX A-series, A10, A40) can get P2P from NVIDIA's own driver through its
mailbox protocol. This driver arms every GA102 for the dynamic BAR1 route and turns that mailbox route off.

Such a board therefore loses its stock P2P here unless it meets the dynamic route's conditions (BAR1 at least VRAM,
`RMForceStaticBar1=0`). This is read from the driver source and untested on such boards.

## Requirements

- A BAR1 at least as large as VRAM on each card, from
  [geforce-bar1-resize](https://github.com/Cinderella-Man/geforce-bar1-resize), with `RMForceStaticBar1=0` set for each
  card (its `zz-geforce-bar1-resize.conf`). The NVIDIA driver must load from the root file system. Some cards need
  `driver_option=on` for this (see below).
- NVIDIA userspace (libcuda, nvidia-smi) of exactly 620.73.04, and a stock 620.73.04 kernel module for the fallback.
- The GSP firmware of 620.73.04 for your cards' chip family (see below).
- Kernel headers for the running kernel, `make` and the compiler the kernel was built with.
- IOMMU off, or in passthrough mode (`iommu=pt`).
- Room in the firmware's 64-bit window of each root bridge for the cards' BAR1. Eight RTX 3090 at 32 GiB on an ASRock
  WRX80 Creator R2.0 needed larger windows per root bridge, set with the UEFI variable `ResourceSizeForEachRb`
  ([#7](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/7)).
- Secure Boot off, or the modules signed with a key the machine trusts.
- For the integrity test: the CUDA toolkit (`nvcc`, any version that supports your GPU and driver 620.73.04; see
  below).

### Cards that already list their BAR1 size

By default geforce-bar1-resize sets `RMForceStaticBar1=0` only for cards it enlarges through `0x610`. A card that
already lists its size (e.g. a stock-ReBAR RTX 3090) keeps static BAR1 and gets no P2P.

Set `driver_option=on` for such a card (or `DRIVER_OPTION=on`) in `/etc/geforce-bar1-resize.conf`, run this command,
then reboot:

```sh
sudo geforce-bar1-resize driver-option --write
```

`p2p-enable.sh` sets `driver_option=on` and the opt-in key (`keys=`) there and runs that command.

### GSP firmware

The GSP firmware of 620.73.04 goes in `/lib/firmware/nvidia/620.73.04/`:

| Chips | Files |
|---|---|
| GA10x and Ada | `gsp_ga10x.bin` and `ucodes_ga10x.bin` |
| Turing | `gsp_tu10x.bin` and `ucodes_tu10x.bin` |

They may also sit below another directory the kernel's firmware loader searches, also as `.xz` or `.zst`. They are in
the `firmware/` directory of NVIDIA's `.run`, which its installer copies there.

Without them RM init fails on every GPU; `p2p-load.sh` and `p2p-install.sh` refuse before changing anything.

### CUDA toolkit

The integrity test was built with CUDA 13.0. CUDA 12.8 fails on glibc 2.41's math headers (`cospi`/`sinpi` exception
specification), so on such a system use a newer toolkit.

## Results

P2P on against P2P off (no peer access, copies staged through host memory) on the machine above.

### Copies and NCCL

| Measurement | P2P on | P2P off |
|---|---|---|
| `p2pBandwidthLatencyTest` unidirectional | 10.27 GB/s | 5.78 GB/s |
| `p2pBandwidthLatencyTest` bidirectional | 19.33 GB/s | 8.66 GB/s |
| P2P write latency | 0.99 µs | 13.6 µs |
| NCCL `all_reduce` bus bandwidth, 1 GiB | 9.33 GB/s | 7.33 GB/s |
| NCCL `all_gather` / `reduce_scatter`, 1 GiB | 8.84 / 8.56 GB/s (about 1.45x) | 6.06 / 5.96 GB/s |
| NCCL `all_reduce` latency, 8 B to 32 KiB | 15-17 µs (1-2 µs slower) | 13-15 µs |

- Correctness: 29/29 byte-exact cases (64 KiB to 1 GiB, `cudaMalloc` and `cuMem`, offsets, both directions, realloc
  stress); a 51-minute soak with vLLM serving (3365 byte-exact runs) and 20 `kill -9` during peer copies: no failures,
  no kernel errors.
- P2P reads are about 10x slower than writes here (10.3 vs 0.99 µs), which matters for software that reads over P2P.

### vLLM

vLLM tensor parallel 2 (HyperQwen upstream, vLLM 0.31), 1 stream. Each cell is prefill / decode tok/s:

| Prompt | base (P2P off) | nccl (NCCL P2P) | car (NCCL P2P + custom all-reduce) |
|---|---|---|---|
| 8k | 2062 / 133.0 | 2273 / 138.3 (+10 % / +4 %) | 2265 / 148.7 (+10 % / +12 %) |
| 32k | 1927 / 120.0 | 2113 / 158.0 (+10 % / +32 %) | 2100 / 157.1 (+9 % / +31 %) |
| 128k | 1478 / 133.2 | 1575 / 132.4 (+7 % / -1 %) | 1577 / 144.3 (+7 % / +8 %) |

With two streams, aggregate decode is +5-7 %. TTFT, the 2-stream rows and the setup are in
[results/hyperqwen-long-context.md](results/hyperqwen-long-context.md).

## How it works

The tinygrad-style patches use a *static* BAR1: the whole of VRAM is mapped into BAR1 up front, and peers write
through that mapping. Static BAR1 counts host-visible memory twice and leaves only about half of VRAM host-visible
(measured on the RTX 3080 20GB: about 10 of 20 GB; see geforce-bar1-resize).

This series uses *dynamic* BAR1 instead. Each allocation a peer accesses gets its own window in the owner's BAR1 when
it is mapped, and the window is removed when it is unmapped. Nothing maps all of VRAM, so with `RMForceStaticBar1=0`
all of VRAM stays host-visible.

### When P2P is on

P2P is on by default for pairs of GA102 GPUs (detected by chip family). Other chips use the route only with
`RMDynBar1P2PEnable=1`, read per card. Pairs with no such GPU, and static-BAR1 pairs that stock NVIDIA supports, behave
as stock.

Like every consumer P2P patch, on a card with the route on (GA102, or opted in) it skips NVIDIA's chipset, topology and
host checks, all but two: two cards on two Intel CPU sockets of the older server generations stay refused, as in stock
([below](#slow-p2p-across-cpu-sockets)), and so do two cards on two root ports of an Intel client CPU
([below](#intel-client-cpus-no-peer-reads-between-root-ports)). Tested only on X99 / Xeon E5 v4, two CPU root ports, no
switch, `iommu=pt`.

### When a pair is refused

A pair is refused when either card:

- is not GA102 and not enabled by the key,
- has `RMDynBar1P2PEnable` set to anything but 1 (the off switch),
- has static BAR1 active (no `RMForceStaticBar1=0`),
- has BAR1 smaller than VRAM,
- or has a non-zero `nv_dynbar1_calib`/`nv_dynbar1_delta`.

It is also refused when `RMForceP2PType`/`RMPcieP2PType` excludes BAR1 P2P, when the two cards sit on two Intel CPU
sockets of the Sandy Bridge-EP to Broadwell-EP/EX generations ([below](#slow-p2p-across-cpu-sockets)), and when they sit
on two root ports of an Intel client CPU with no PCIe switch in common
([below](#intel-client-cpus-no-peer-reads-between-root-ports)).

A refused pair gets no peer access (`cudaDeviceCanAccessPeer` 0, copies staged through the host). The kernel log gets
rate-limited `DynBar1P2P:` error lines naming the card and the reason.

### Slow P2P across CPU sockets

On a server with two or more CPU sockets, P2P between cards on different sockets crosses the link between the CPUs
(QPI, UPI). On Intel's older server CPUs that path is far slower than copying through host memory. An outside report
measured it on an HP DL580 Gen9 with four Xeon E7-8890 v4 and RTX 2080 Ti cards on PCIe 3.0 x16 root ports of
different sockets: about 0.23 GB/s for peer writes (`cudaMemcpyPeer`, kernel stores) and 1.3 GB/s for peer reads,
every copy byte-exact, while copies through host memory on the same machine ran about 25 times faster. Turning ACS
off or the IOMMU off raised it to at most 0.4 GB/s.

NVIDIA's stock driver refuses such pairs: for the Intel root ports of the X58/5520 IOH and of Sandy Bridge-EP, Ivy
Bridge-EP/EX, Haswell-EP/EX and Broadwell-EP/EX (device IDs `3408`-`3411`, `3420`, `3421`, `3c02`-`3c0b`,
`0e02`-`0e0b`, `2f01`-`2f0b`, `6f01`-`6f0b`), two cards whose root ports sit on different buses (one per socket) get
`TNS` (topology not supported) in `nvidia-smi topo -p2p r`. Up to `b70b69c` this driver skipped that check with the
rest, offered P2P on those pairs (`OK`), and programs used the slow path. It now keeps it: such a pair gets `TNS`, no
peer access, copies staged through host memory, a `DynBar1P2P: ... peer on another Intel CPU socket` line in the
kernel log, and `p2p-check.sh --pairs` says `not supported` with both root ports. Cards on one socket, and NVLink
pairs on any socket, are not affected. To measure the slow path anyway, set `ForceP2P=0x11` for the cards
(`NVreg_RegistryDwords`, as in stock); `p2p-check.sh` still lists the pair as not supported and skips it, so run
`contrib/integrity/p2p-integrity --pair A B` by hand.

Other platforms (Intel from Skylake-SP on, AMD) are not in NVIDIA's list and are not refused; nobody has measured P2P
across their sockets with this driver. Compare the bandwidth from `p2p-check.sh --integrity` with a copy through host
memory before you rely on it. To see which socket a card is on:

```sh
nvidia-smi topo -m
```

`SYS` between two GPUs means across sockets; `PHB`, `PXB` or `PIX` means one socket. `NODE` usually means one socket
with several root complexes (EPYC, Threadripper), but with NUMA turned off in the firmware two sockets show as `NODE`
too ([#6](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/6)). `lspci -tv` shows the root port above each
card, and `cat /sys/bus/pci/devices/<card>/numa_node` its socket (`-1` or `0` for all with NUMA off).

### Intel client CPUs: no peer reads between root ports

Intel's client CPUs (Core, and the Xeon E3, E and W-1x00 built on the same dies) forward peer writes between their
PCIe root ports, but not peer reads. NVIDIA says so in
[NVIDIA/open-gpu-kernel-modules#1253](https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1253#issuecomment-5035433619):
"Intel client CPUs are known to only support PCIe P2P writes." An outside report,
[noon-at-cgn/geforce-dynbar1-p2p#9](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/9), shows what that did
with this driver: two RTX 3090 on the CPU root ports of a Core i7-11700K (Z590, no switch) got `OK` in
`nvidia-smi topo -p2p` and peer access in CUDA, peer copies and kernel stores were byte-exact, but kernel loads
through the peer pointer returned wrong data for every word, with no Xid, AER or DMAR line. Write-only P2P is no way
out: with `ForceP2P=0x210` (reads off, writes on) CUDA offered no peer access at all.

NVIDIA's stock driver grants BAR1 P2P reads only to cards below a common PCIe switch, or on an AMD Ryzen or a Sapphire
Rapids Xeon. Up to `44562b5` this driver skipped that check with the rest. It now refuses a pair whose cards sit below
two different Intel root ports of an Intel client CPU: `TNS` in `nvidia-smi topo -p2p`, no peer access, copies staged
through host memory, a `DynBar1P2P: ... root port of an Intel client CPU` line in the kernel log, and `not supported`
with both root ports and the CPU's family and model in `p2p-check.sh --pairs`. Cards below one PCIe switch (on one root
port) are not refused: their peer traffic turns at the switch. A `ForceP2P` set by the user overrides the refusal, as
for the CPU sockets above.

The driver tells a client CPU by its CPUID family and model: the client models from Sandy Bridge to Panther Lake,
Wildcat Lake and Nova Lake, named as in Linux's `intel-family.h` (the list is in `p2p_caps.c` and `contrib/chips.sh`).
Not refused: the server dies and the HEDT and workstation parts built on them (X99 with a Xeon E5 v4, where this driver
passed the integrity test; Core X; Xeon W-2x00, W-3x00 and later), Atom-based parts such as Alder Lake-N, client
models newer than the list, and VMs whose root ports are not Intel's. There, `p2p-check.sh --integrity` is the test:
`load MISMATCH` with byte-exact `push`, `pull` and `store` points to the same limitation.

### Changes on top of dingiv's branch

On top of dingiv's dynamic BAR1 branch, this repository adds:

- Managed (UVM) and HMM memory never use a BAR1 peer; their peer copies take the host path, backed by a zeroed sink
  and proven by the read-only counters `uvm_bar1_gate_pairs` and `uvm_bar1_gate_trips` (must stay 0).
- The debug knobs `nv_dynbar1_calib`/`nv_dynbar1_delta` are read-only (non-zero refuses every window), and peer
  windows that are not 2 MiB aligned in BAR1 are refused.
- The second RM mapping route (`NVOS46_FLAGS_P2P`) is refused for a peer without static BAR1, counted in
  `nv_dynbar1_rm_p2p_refused` with a rate-limited log line.
- Teardown and lock fixes: peer windows are drained before the UVM device is freed, under the API lock; a duplicated
  handle's window is freed on every path; a failed lock acquisition never unlocks; the OOM path releases its locks.
- Defaults: no mailbox fallback without a mailbox; the hugepage pin fast path is off (`nv_hugetlb_pin_fast_path`);
  `NVreg_EnableResizableBar` defaults to 0 as in stock; P2P on by default on GA102 with the refusals above.
- GPUs are probed in PCI bus order, as in the proprietary build, so GPU numbering and the console card stay put.
- It builds on kernels that carry only half of the dma-buf rename (`dma_buf_move_notify()` renamed to
  `dma_buf_invalidate_mappings()`, the `move_notify` callback not yet), as some Ubuntu 7.0 kernels do: the function
  and the callback are checked apart, Canonical's fix for its own 615.71.09 packages. NVIDIA's 620.73.04 checks only
  the callback, and `nvidia-uvm` fails to build there.

## Build and install

### Build

```sh
git clone https://github.com/Cinderella-Man/geforce-dynbar1-p2p && cd geforce-dynbar1-p2p
make modules -j"$(nproc)"
(cd kernel-open && sha256sum nvidia*.ko > SHA256SUMS)    # the pins the scripts check
```

### Configure

The scripts are in `contrib/`. In `contrib/config.sh`, set:

- `OUT`: the full path of `kernel-open`.
- `GPUS`: the card addresses from `lspci -Dnn -d 10de::0300`, separated by spaces inside one pair of quotes, never
  commas.

For example:

```sh
GPUS="0000:01:00.0 0000:02:00.0"
```

Only 4-digit PCI domains work: cards behind Intel VMD, whose domains look like `10000:`, are not supported. `GPUS`
lists only GA102 cards or cards of an opt-in chip; the scripts refuse the others and say why.

Unlike `GPUS`, the driver's per-device line separates with semicolons (`pci=<address>;RMForceStaticBar1=0;` per
card). geforce-bar1-resize writes it (`driver_option=on` for cards it does not enlarge through `0x610`).

About the scripts:

- Every program using the GPUs must be stopped first (or set `DRAIN_CMD` and `RESTORE_CMD`). On Ubuntu that includes
  `nvidia-persistenced`, which its `71-nvidia.rules` starts, and those rules also run `modprobe -r nvidia-modeset`
  (`-drm`, `-uvm`) when the driver is removed, which can fight the swap
  ([#5](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/5)): the
  [P2P guide's step 12](https://github.com/Cinderella-Man/how-to-enable-p2p-on-nvidia-gpus/blob/main/docs/procedure.md#12-prepare-the-live-swap-stop-everything-that-reloads-the-stock-driver)
  overrides the rule and masks `nvidia-persistenced` for the swap.
- Each script that changes something takes `--dry-run` (print the plan, change nothing) or `--yes`.
- `p2p-load.sh` and `p2p-install.sh` refuse any `.ko` of the build that does not match `SHA256SUMS`.

### Load by hand

Nothing is installed this way; a reboot loads what modprobe resolves.

```sh
sudo contrib/p2p-load.sh --yes       # from stock or this build: insmods the build with the options below
sudo contrib/p2p-check.sh            # read-only; exit status = number of FAIL lines; moves no data, so a clean run
                                     # ends in SETUP OK, DATA NOT CHECKED (--integrity checks the data: ALL PASS;
                                     # NO P2P ON THIS MACHINE, exit status 1, when the driver refuses every pair)
sudo contrib/p2p-rollback.sh --yes   # stock without a reboot (by path if a boot install exists; it stays)
sudo contrib/p2p-rollback.sh --yes --to-installed   # reload the boot install instead
```

Module options used (the per-card string is the one geforce-bar1-resize writes):

```
nvidia      NVreg_RegistryDwordsPerDevice="pci=0000:01:00.0;RMForceStaticBar1=0;pci=0000:02:00.0;RMForceStaticBar1=0;" NVreg_EnableResizableBar=0
nvidia_uvm  uvm_disable_hmm=1
```

All tests ran with `uvm_disable_hmm=1`.

### Turn P2P off

To turn P2P off, add `RMDynBar1P2PEnable=0;` after each card's `RMForceStaticBar1=0;` in the `nvidia` options line
above. Never set the global `NVreg_RegistryDwords`.

`P2P_ENABLE=0` in `config.sh` applies to both setups: without it the checks fail on a card that has
`RMDynBar1P2PEnable=0`. The boot install also needs the per-card entry:

| Setup | What to set |
|---|---|
| Load by hand | `P2P_ENABLE=0` in `config.sh` |
| Boot install | `P2P_ENABLE=0` in `config.sh`, and `[<address>]="keys=RMDynBar1P2PEnable=0;"` per card in the `CARD` list of `/etc/geforce-bar1-resize.conf` (or a hand edit of `zz-geforce-bar1-resize.conf`, which geforce-bar1-resize keeps when it rewrites the file) |

The driver then repeats a rate-limited `... (P2P off)` line, as expected. `P2P_ENABLE=1` writes
`RMDynBar1P2PEnable=1;` instead (the trial load of the opt-in).

### Boot install

Verified over boots on the tested platform and in most compatibility reports (#2, #3, #4, #5, #8, #10). #1 here
boots the installer's file layout with its own BAR1 service as the loader, over two reboots; #3 here installs the
build as a dkms package.

```sh
sudo contrib/p2p-install.sh --yes    # for the running kernel only
sudo reboot
sudo contrib/p2p-check.sh
```

The installer:

1. backs up to `/var/backups/p2p-modules/`,
2. copies the modules to `/lib/modules/<kernel>/updates/p2p/`,
3. writes `/etc/depmod.d/p2p.conf` (one `override` per module, this kernel only) and
   `/etc/modprobe.d/zz-nvidia-p2p.conf`,
4. runs `depmod`.

Stock modules stay in place; other kernels boot stock. The installer refuses if the initramfs holds nvidia, or if a
`depmod.d` file read after `p2p.conf` overrides one of the modules for this kernel (the last `override` read wins).

### Fallback to stock

One command, then reboot:

```sh
sudo contrib/p2p-fallback.sh --yes
```

`--live` also swaps the running driver. If the P2P kernel does not come up, boot another kernel and run it with
`KVER=<P2P kernel>`.

### Upgrade a 615.71.09 install

The scripts load this build only over the stock 620.73.04 driver (or over this build), so a machine with the
615.71.09 version installed goes back to stock first:

1. Move the 615.71.09 boot install aside, then reboot: stock 615.71.09 comes up.

   ```sh
   sudo contrib/p2p-fallback.sh --yes
   ```

   The per-card `RMForceStaticBar1=0` option stays, and so does geforce-bar1-resize.
2. Install NVIDIA's 620.73.04 driver (user space and stock kernel module) the way you installed 615.71.09, and its
   GSP firmware ([GSP firmware](#gsp-firmware)). If you held the 615 packages, release them first and hold the 620
   ones afterwards. Reboot: stock 620.73.04 comes up.
3. In your clone, `git checkout main && git pull`, then [Build](#build), [Load by hand](#load-by-hand) with
   `p2p-check.sh --integrity`, and the [Boot install](#boot-install) as for a new install.

Integrity PASSes recorded under 615.71.09 name that build, so `p2p-enable.sh` wants a new PASS before it turns an
opt-in card on again.

### If something fails

If the kernel log shows `RmInitAdapter failed` or `init failed during probe` right after `nvidia.ko` is loaded,
`p2p-load.sh` unloads it at once, loads nothing else and goes back to stock. If it cannot unload it, it stops as
below.

`p2p-rollback.sh` checks its own load of `nvidia.ko` the same way. It stops in these cases:

- RM init fails with that driver too: it unloads it, loads nothing else and stops.
- A load fails: it stops the same way.
- It refuses before it loads anything, after `p2p-load.sh` handed over with no nvidia module loaded: it stops the same
  way. With one loaded, it resumes udev and leaves the modules as they are.

Before it lets udev run the events it held back, it writes `/run/modprobe.d/zz-p2p-stop-nvidia.conf`. That file
blocks every nvidia module so that no udev rule loads the failing driver again: an `install <module> /bin/false` line
stops a load by name, a `blacklist <module>` line a load by alias (udev's `modprobe -b`), which with 620.73.04 got past
the install line alone ([#4 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/pull/4)). Then it reports what `lsmod` shows; if
nvidia could not be unloaded, it says the modules are still loaded: reboot now.

The block is in `/run`, so it is gone after a reboot. The next boot loads the same driver (what modprobe resolves; the
message names it), which fails the same way unless the cause, e.g. missing GSP firmware, is fixed first.

To retry without a reboot once it is fixed, remove the block by hand:

```sh
sudo rm /run/modprobe.d/zz-p2p-stop-nvidia.conf
```

### Old paths

The scripts were in `contrib/3080-20g/` up to this release. `contrib/3080-20g/p2p-*.sh` still work for this one
release: each runs the script of the same name in `contrib/` with the settings of `contrib/3080-20g/config.sh`
(unless `P2P_CONFIG` is set) and prints a note.

`contrib/3080-20g/common.sh`, which geforce-bar1-resize's tests source, loads `contrib/common.sh` the same way. Move
your settings to `contrib/config.sh`; the old directory goes in the next release.

`P2P_ENABLE=1` used to mean the driver default. In `contrib/config.sh` it now writes `RMDynBar1P2PEnable=1` for every
card and the checks want it (leave it empty for the default). Read from `contrib/3080-20g/config.sh`, 1 keeps its old
meaning for this release, with a note.

## Opt-in for other chips

This is for:

- a pair of Turing, Ampere (not GA102) or Ada cards, or a GA102 card paired with another Ampere chip (two different
  chips: CUDA itself refuses them unless the shim of the note under Verdicts makes it see one chip);
- steps 1-3 also for a GA102 pair that says "on by default, untested" (step 4 then only matters for a card with static
  BAR1).

Before you start, have geforce-bar1-resize in place (BAR1 at least VRAM), the build and `SHA256SUMS` as above, and the
GPUs otherwise idle. The trial load of step 2 passes `RMForceStaticBar1=0` itself, so it works before
`driver_option=on` is set.

### Steps

```sh
contrib/p2p-check.sh --pairs                          # 1. chips and verdicts: the pair should say "untested"
sudo env P2P_ENABLE=1 contrib/p2p-load.sh --yes       # 2. trial load with RMDynBar1P2PEnable=1 per card; nothing persisted
sudo contrib/p2p-check.sh --integrity                 # 3. the check plus the integrity test of every pair
sudo contrib/p2p-enable.sh --yes 0000:01:00.0 0000:02:00.0   # 4. after a PASS: key and driver_option=on from the next boot
sudo contrib/p2p-install.sh --yes && sudo reboot      # 5. boot install, if not done yet
sudo contrib/p2p-check.sh                             # 6. the pair says "opted in (on, ...)"
```

Then please send a compatibility report with the report file of step 3 (also when it failed).

If step 3 fails, this returns to stock; nothing was persisted:

```sh
sudo contrib/p2p-rollback.sh --yes
```

The gate is per card, not per pair: a PASS of card C with card D lets `p2p-enable.sh` enable C, also for use with
another card E.

Turning a GA102 card back on that you turned off through `keys=` (`p2p-enable.sh --yes <card>`) also needs a PASS (or
`--skip-integrity`). An `RMDynBar1P2PEnable` you added by hand to `zz-geforce-bar1-resize.conf` has to be removed
there, by hand.

### What p2p-enable.sh changes

`p2p-enable.sh` works through geforce-bar1-resize's per-card entry in `/etc/geforce-bar1-resize.conf` (no second
modprobe.d file). It sets:

- `keys=RMDynBar1P2PEnable=1;` for an opt-in chip (not for GA102, which is on by default);
- `driver_option=on` for every card that has no `RMForceStaticBar1=0` in what modprobe reads (resize-only cards and
  cards whose firmware BAR1 is already large; geforce-bar1-resize's default `auto` keeps their static BAR1).

Then it runs `geforce-bar1-resize driver-option --write`, which writes `zz-geforce-bar1-resize.conf`. Along the way it:

- writes an address entry with `ids=`, so a different card that later sits at that address is not touched;
- keeps the other settings of the entry the card used before;
- checks the result with `geforce-bar1-resize driver-option --print` before it writes anything (a card outside
  geforce-bar1-resize's scope stops here);
- backs up the config and the option file to `/var/backups/geforce-dynbar1-p2p/`;
- checks both the key and `RMForceStaticBar1=0` in what modprobe reads afterwards, and puts both files back if
  `--write` or that check fails.

It refuses:

- a card without a PASS of step 3 recorded for it with the nvidia build that boots (the boot install, else the build
  in `OUT`);
- a BAR1 smaller than VRAM;
- Blackwell, datacenter and unknown chips (GeForce Blackwell keeps static BAR1 and NVIDIA's own P2P).

A PASS is recorded only when the check in step 3 had no FAIL line. `--skip-integrity` enables anyway, at your own
risk.

### Undo, or set it by hand

`p2p-enable.sh --yes --undo <cards>` removes the `RMDynBar1P2PEnable=1` it set (it records those cards in
`/var/lib/geforce-dynbar1-p2p/enabled`). A key you set yourself, `=0` (P2P off) or `=1`, stays, and `driver_option=on`
stays (it only keeps all of VRAM host-visible).

By hand: add `driver_option=on` and `keys=RMDynBar1P2PEnable=1;` to the card's entry in the `CARD` list, then run:

```sh
sudo geforce-bar1-resize driver-option --write
```

### Reports wanted: RTX 2080 Ti 22GB and RTX 4090 48GB

The opt-in route is untested on every chip: the integrity test can find a broken route, it cannot prove a working one.
Two memory-modded cards are the reason the opt-in exists, and neither has been tested with this driver yet. Reports
are wanted, PASS or FAIL:

| Card | Chip | BAR1 | GSP firmware |
|---|---|---|---|
| RTX 2080 Ti 22GB | TU102 | a 32 GiB BAR1 | `gsp_tu10x.bin` and `ucodes_tu10x.bin` |
| RTX 4090 48GB | AD102 | a 64 GiB BAR1 | `gsp_ga10x.bin` and `ucodes_ga10x.bin` |

Both need:

- a BAR1 at least as large as VRAM (geforce-bar1-resize can set it; its route on TU102 and AD102 is untested);
- `RMForceStaticBar1=0` for the card (with a BAR1 that large the driver otherwise turns static BAR1 on, and the verdict
  says `static BAR1 on <card>`);
- the GSP firmware above from the 620.73.04 userspace;
- `RMDynBar1P2PEnable=1`, which `p2p-enable.sh` sets after an integrity PASS (steps 2-4).

### Duanyll's RTX 4090 48GB runs

For the RTX 4090 48GB, Duanyll's notes in [`docs/48g-4090-p2p/`](docs/48g-4090-p2p/) record their own runs of the
per-allocation dynamic BAR1 route this driver builds on ("Method 3").

Their 595.71.05 build ran on 8 cards with a 32 GB BAR1 each, with checked peer copies at 22.7 GB/s and NCCL
`all_reduce` at 20.4 GB/s. The results are in [`method3-test-results.md`](docs/48g-4090-p2p/method3-test-results.md),
the raw logs in [`hw-logs-2026-07/`](docs/48g-4090-p2p/hw-logs-2026-07/).

Their 615.71.09 port was only compiled, not run ([`615-port.md`](docs/48g-4090-p2p/615-port.md)).

These are their results, not this driver's. This driver refuses a BAR1 smaller than VRAM, so it gives that 32 GB
setup no P2P and needs the 64 GiB BAR1.

## Integrity test

This runs the read-only check, then for each pair in `GPUS` the CUDA program `contrib/integrity/p2p-integrity`:

```sh
sudo contrib/p2p-check.sh --integrity [--max-mib N]
```

The program is built from `p2p-integrity.cu` by `contrib/integrity/build.sh` on first use: `nvcc` from `NVCC`, else
the newest of `PATH`'s and `/usr/local/cuda*`'s that the driver runs (its CUDA version in `nvidia-smi`). Under `sudo`,
whose `PATH` drops `/usr/local/cuda/bin`, that still finds the toolkit there instead of an older `/usr/bin/nvcc`. Run the test with nothing else on the GPUs and a way to reboot the machine (see Time limits
and hangs).

### Output and report

Each pair gets `PASS integrity A <-> B (max-mib N, C cases)` or `FAIL ...`. With `RMDynBar1P2PEnable=0` for the cards
(P2P off) the test reports `NO_P2P` and copies nothing.

The default run is 264 cases (2112 transfers, about 1.4 TiB moved) and allocates up to `--max-mib` on each card. On
the two cards of Tested on it took about 3.7 minutes (219 s, 1403.6 GiB copied; bandwidth 10.27 GB/s each way,
19.4 GB/s both ways). That is well inside the default limits below, which leave room for slower links and chips.

The whole output, with a short system summary (kernel, IOMMU options, CPU, board, PCIe paths and links, nvidia-smi
topology; no serial numbers or GPU UUIDs), goes to `/var/lib/geforce-dynbar1-p2p/reports/<time>/report.txt`. Attach
that file to the compatibility report. Check it for paths and names before posting.

Each PASS is recorded in `/var/lib/geforce-dynbar1-p2p/integrity-pass` with the size and the number of cases.
`p2p-enable.sh` accepts only a PASS of the full default run (`--max-mib` 4096 or more, 264 cases or more), made with
the build that boots, and not before that build was made (the time of `OUT`'s `nvidia.ko`, when `OUT` holds that
build): the file keeps every PASS ever recorded on the machine, and a rebuild for another kernel has to pass again. It
prints the PASS it counts, with its date and the partner card. That number
is absolute: a card whose free memory cannot hold the 4 GiB size (6 GB cards, or a card in use) skips it and stays
below 264 cases. It can be enabled only with `--skip-integrity`, after a PASS at the sizes it can hold.

### What it tests

1. Peer access must be offered both ways (`cudaDeviceCanAccessPeer` and the P2P access attribute) and enabled.
   Otherwise the driver would stage copies through host memory and nothing is tested (`NO_P2P`; for an untested pair,
   do the trial load first).
2. Each GPU first checks its own fill and compare kernels against the host.
3. The copy cases below.
4. Then the copy bandwidth: 256 MiB x 20 in each direction and both ways at once, with the copied data checked.

The copy cases cover `cudaMalloc` and `cuMemCreate`/`cuMemMap` memory with:

- sizes from 4 KiB through the 2 MiB window edges, 64 MiB and 256 MiB to 1, 2 and 4 GiB (`--max-mib`, default 4096);
- each size twice: the whole buffer, and a range whose ends are not 2 MiB aligned (8-byte granular), with guard bands
  below and above it;
- six patterns: random, zeros, ones, 0x55/0xAA, address, walking one;
- both directions, four transfers each (table).

| Transfer | What it does |
|---|---|
| *push* | peer copy on the source GPU, a peer write |
| *pull* | peer copy on the destination GPU, a peer read |
| *store* | a kernel writes the peer's buffer through the peer pointer |
| *load* | a kernel reads and compares the peer's buffer |

The destination starts as the complement of the pattern. Afterwards every 64-bit word is compared on its GPU (the
guard bands must be unchanged), plus 4 KiB at each end and edge on the host. A canary buffer on each GPU catches stray
writes outside the tested buffers.

### When a pair FAILs

The test sees only the two cards of the pair (`CUDA_VISIBLE_DEVICES` set to their UUIDs, which are not printed). The
pair FAILs:

- when no case ran, or a size up to 1 GiB was skipped for lack of free memory (stop other GPU programs);
- on new kernel-log lines during the test: Xid and `DynBar1P2P:` lines that name one of its two cards (other GPUs in
  the machine do not count), and any AER, DMAR or `RmInitAdapter` line;
- on a change of `nvidia_uvm.uvm_bar1_gate_trips` or `nvidia.nv_dynbar1_rm_p2p_refused`;
- when it runs out of time (below).

A `MISMATCH` names the transfer, the number of wrong 64-bit words and the first and last of them, each with the value
read and the value expected, as in
`load MISMATCH 512 words, first at byte 0x0: read 0xffffffffffffffff, expected 0x...; last at byte 0xff8: ...`.
For `load` the value read is what the kernel got through the peer pointer: all ones points to peer reads that fail on
the way. For `push`, `pull` and `store` it is what the destination holds: inside the copied range, the complement of
the expected value is a word the transfer did not write.

### Time limits and hangs

| Limit | Default | Override with |
|---|---|---|
| Each transfer and compare | 120 s + `--max-mib`/64 s | `INTEGRITY_OP_TIMEOUT` |
| The whole pair | 1200 s + `--max-mib`/2 s | `INTEGRITY_TIMEOUT` |

A hung peer transfer ends in `FAIL integrity A <-> B: timed out` and the last kernel-log lines, not in a hang. No
further pair is tested in that run (reboot first).

A slow pair that reaches the limit for the whole pair, with every complete case byte-exact, no transfer over its own
limit and no new kernel-log events, ends in `FAIL integrity A <-> B: incomplete` instead, with a larger
`INTEGRITY_TIMEOUT` estimated from the cases done, and the next pair is tested. A slow pair is a hint to compare its
bandwidth with copies through host memory ([Slow P2P across CPU sockets](#slow-p2p-across-cpu-sockets)).

A hang inside the kernel driver itself (the test process stuck in the kernel, state `D` in `ps`) cannot be timed out.
Then neither the test's own limit (exit 4) nor the outer `timeout` can end it, `--integrity` hangs too, and only a
reboot frees the GPUs.

## Tests

Run the script tests as a normal user. Nothing in them needs a GPU.

```sh
tests/contrib/run.sh
```

It runs the scripts against a fake sysfs tree, a fake `/lib/firmware` and stand-ins for nvidia-smi, modprobe, insmod,
rmmod, modinfo, dmesg and geforce-bar1-resize. It covers:

- the chip table (against `pci.ids` when one is found, `PCI_IDS=`);
- pair verdicts, and the `card_ok` texts geforce-bar1-resize's own tests rely on;
- `p2p-check.sh` (`--pairs`, the check, `--integrity` with a stand-in test binary) and `p2p-enable.sh`;
- the `p2p-load.sh` plan, and the GSP firmware check of `p2p-load.sh` and `p2p-install.sh`;
- the `depmod.d` overrides: what `p2p-install.sh` writes and refuses, and the check that modprobe resolves to the boot
  install;
- a load whose RM init fails and a normal load;
- the old entry points, the build script, and shellcheck.

With `nvcc` present it also compiles `p2p-integrity.cu` and runs its host-only `--selftest`.

## NCCL and vLLM settings

- For GPUs on separate CPU root ports set `NCCL_P2P_LEVEL=PHB` (or `SYS`); the log then shows `via P2P`, not `via SHM`.
  The same for a chipset card with a CPU-slot card (`PHB` too): three RTX 3060s on an X570 needed it for P2P on every
  link ([#3 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/3#issuecomment-7739457931)).
  Compare first on a slow link: over PCIe 3.0 x4 (OCuLink) NCCL moved large messages faster through host memory than
  with P2P ([#4](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/4)).
- vLLM's custom all-reduce needs P2P. On vLLM 0.31 it added 8-12 % single-stream decode at 8k and 128k with no prefill
  cost; measure on your vLLM version.
- `VLLM_SKIP_P2P_CHECK` defaults to 1: vLLM trusts `cudaDeviceCanAccessPeer`, so custom all-reduce follows the driver.

## Known behaviour

- Freeing a buffer while a peer copy into it is pending kills that process's CUDA context (Xid 31), as stock does.
- Two `unixCallVideoBIOS ... vesa call failed` lines per `nvidia_drm` unload are benign (stock open modules too).
- nvidia-smi *BAR1 Used* grows when peer access maps a peer's allocations; when BAR1 is full, new peer mappings fail.
- One card behind the chipset: P2P can be slower than copies through host memory in one direction. On an X870 with the
  RTX 3090 Ti in the CPU slot and an RTX 3090 behind the chipset (PCIe 4.0 x4), copies into the chipset card ran at
  2.24 GB/s, back at 6.42 GB/s, and through host memory on the stock driver at 4.65 GB/s
  ([#10](https://github.com/noon-at-cgn/geforce-dynbar1-p2p/issues/10)). Compare `p2p-check.sh --integrity`'s
  bandwidth with host staging in both directions before relying on P2P there.
- Two cards behind one chipset: on an X570 (two RTX 3060s at PCIe 4.0 x4 each) P2P passed at 6.45 GB/s each way,
  and 6.45 GB/s in all both ways at once ([#3 here](https://github.com/Cinderella-Man/geforce-dynbar1-p2p/issues/3#issuecomment-7739457931)).

## Not tested

- GA102 cards without a report (on by default); the other chips (opt-in) except GA106 and GA104 (#3 here, #5 here);
  PCIe switches except the PEX8749 (PCIe 3.0) of #3 here; driver versions other than 615.71.09 and 620.73.04 (620.73.04
  only in the rows that name it); Windows. Mixed GA102 pairs and more than two GPUs only in the compatibility
  reports above (mixed: #4, #10; three cards: #1 here, #4 here, the two X570 rows; four: #3, #3 here; eight: #7).
- GPU or root-port reset while peer windows are open; soaks longer than those above.

## Credits

- [NVIDIA open-gpu-kernel-modules](https://github.com/NVIDIA/open-gpu-kernel-modules): the driver (`README.NVIDIA.md`).
- [tinygrad](https://github.com/tinygrad/open-gpu-kernel-modules): the original consumer P2P patch over static BAR1,
  2024 ([README](https://github.com/tinygrad/open-gpu-kernel-modules/blob/550.54.15-p2p/README.md)).
- [aikitoria](https://github.com/aikitoria/open-gpu-kernel-modules): ports to newer drivers, NVLink and mixed-generation
  BAR1 P2P, faster hugepage registration ([615.71.09-p2p README](https://github.com/aikitoria/open-gpu-kernel-modules/blob/615.71.09-p2p/README.md)).
- [Duanyll](https://github.com/Duanyll/open-gpu-kernel-modules): dynamic BAR1 P2P ("Method 3", per-allocation windows
  for BAR1 smaller than VRAM) on 615.71.09 with DKMS packaging ([README](https://github.com/Duanyll/open-gpu-kernel-modules/blob/615.71.09-p2p-48g/README.md)).
- [dingiv](https://github.com/dingiv/open-gpu-kernel-modules): the RTX 3080 20GB fixes (2 MiB window placement), mixed
  static/dynamic pairs, `nv_dynbar1_reserve_mb`, and the test documentation in `docs/20g-3080-p2p/` of this tree.

## Licence

NVIDIA's dual MIT/GPLv2 licence, unchanged; see `COPYING`.
