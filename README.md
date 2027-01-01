# daisy19 kernel for Orange Pi RV2

[日本語](#日本語) | [English](#english)

## 日本語

Fedora のカーネルに、Orange Pi RV2 (SpacemiT K1、riscv64) 用の修正を加えて作り直したものです。加えている修正は、どれも Fedora の 7.3.11-300.fc45 には入っていません (2027-01-02 に確認)。

これは非公式のカーネルで、Fedora の公式パッケージではありません。対応するのは Fedora 45 だけです。メンテナは Minori Ikeda です。

### 状態 (2027-01-02)

パッケージはまだ公開していません。先にパッチとスクリプトを置いています。

Wi-Fi のパッチと、投稿された GPU のパッチを入れた以前のビルド (7.3.11-300.rv2.3) が、Orange Pi RV2 (8 GB) 1 台で動いています。GPU は、デバイスツリーを手で直して無効にしています。熱対策は、デバイスツリーの変更として同じ機械で試しました。パッケージに組み込んだ形では、まだビルドしていません。

この試験機では、液晶と Bluetooth の設定もデバイスツリーに加えています。この 2 つは、このリポジトリには含まれません。

わかっている問題: 試験機の有線 LAN で、受信の CRC エラーが記録されています。2 回の測定では、受信フレーム数の約 0.6% と約 1.2% でした。原因は不明で、ほかのカーネルとの比較もまだしていません。

### Fedora のカーネルに加えているもの

| 場所 | 内容 | 実機での確認 |
|---|---|---|
| `omni-on-7.3.11.patch.zst` | Fedora RISC-V Omni カーネル 7.3.5-300.0 の変更を 7.3.11 に移植したもの。ほかの機種向けの変更も含みます | RV2 1 台で、起動、周辺機器、負荷試験を確認。個々の変更をすべて試したわけではありません |
| `patches/1-wifi` | `mmc: sdhci-of-k1` の修正 8 件 (Long Wan 氏と Yixun Lan 氏が作成し、Yixun Lan 氏が投稿したもの) と、内蔵 Wi-Fi を有効にする当方の変更 | 済み |
| `patches/2-gpu` | メーリングリストに投稿された、SpacemiT の電源ドメインと PowerVR GPU のパッチ 7 件と、RV2 の GPU を無効にしておく当方の変更 | **GPU の動作は未確認。そのため無効にしています** |
| `patches/3-thermal` | 80℃ で CPU を減速し、2 つの CPU クラスタが共有する電源を 1.05 V に保つ変更 | デバイスツリーの変更として済み |
| `auto/kernel-local` | 設定の変更。SpacemiT の電源ドメインのドライバを有効にし、ベクトル命令によるユーザー空間とのコピーを止め (K1 でデータが壊れるという報告があるため)、CMA 領域を 128 MB にします | 電源ドメインのドライバの動作と、CMA の 128 MB は未確認。ほかは済み |

`patches/` にある、ほかの方が書いたパッチの作者名は、元のまま残しています。`omni-on-7.3.11.patch.zst` は変更を 1 つの差分にまとめたもので、個々の作者名は含みません。

spec ファイルでは、BTF を残し、モジュールから DWARF デバッグ情報を除くように変えています。Wi-Fi のファームウェアは、このリポジトリに含まれません。

### 版番号

例えば `7.3.11-301.daisy19.1.fc45` は、Fedora の `7.3.11-300.fc45` をもとにした 1 回目の daisy19 ビルドという意味です。元のパッケージより新しいと判定されるように、Fedora の番号に 1 を足しています。

### スクリプト

- `auto/prepare.py` は、ソースパッケージの Fedora の署名を確かめ、パッチを当てて spec ファイルを作ります。すでに取り込まれている個別のパッチは省きます。それ以外に当たらないパッチがあれば止まります。対応するのは Linux 7.3 系だけで、ほかの系列でも止まります。
- `auto/build.sh` は、podman のコンテナの中でパッケージを作ります。x86_64 の PC でのクロスビルドです。
- `auto/check.sh` は、できたパッケージを検査します。
- `auto/nightly.sh` は、Fedora 45 の新しいカーネルを探し、上の手順を順に実行します。公開やインストールはしません。

カーネルの設定は、Omni の設定 (`omni-configs-7.3.5.tar.zst`) に、Fedora 側だけにある項目を `merge-config.py` で足し、最後に `auto/kernel-local` を加えて作ります。`config-rv2.3` は、検査で比べる基準です。

コンテナイメージ `rv2kb` を作る手順は、まだそろっていません。`auto/ctr-setup.sh` は、その一部で、コンテナの中に必要なパッケージを入れるスクリプトです。そのため、このリポジトリだけではビルドできません。新しい版を見つけてから検査までの自動の流れも、まだ通しで試していません。

### ライセンス

Linux カーネルと同じ GPL-2.0-only です。全文は `COPYING` にあります。個々のファイルに SPDX の表示があるときは、それに従います。

## English

This is the Fedora kernel rebuilt for the Orange Pi RV2 (SpacemiT K1, riscv64) with additional changes. None of these changes are in Fedora's 7.3.11-300.fc45 (checked on 2027-01-02).

This is an unofficial kernel, not an official Fedora package. Only Fedora 45 is supported. The maintainer is Minori Ikeda.

### Status (2027-01-02)

No package has been released yet. The patches and the scripts are published first.

An earlier build with the Wi-Fi patches and the posted GPU patches (7.3.11-300.rv2.3) is running on one Orange Pi RV2 (8 GB). Its GPU is disabled by a manual change to the device tree. The thermal changes were tested on the same board as a device tree change. They have not been built into a package yet.

The device tree on this test board also contains settings for an LCD and Bluetooth. Those two are not included in this repository.

Known problem: receive CRC errors are recorded on the wired Ethernet port of the test board. In two measurements they were about 0.6% and 1.2% of the received frames. The cause is unknown, and it has not been compared with other kernels yet.

### What is added to the Fedora kernel

| Location | Content | Tested on the board |
|---|---|---|
| `omni-on-7.3.11.patch.zst` | Changes from the Fedora RISC-V Omni kernel 7.3.5-300.0, ported to 7.3.11. They include changes for other boards | Boot, peripherals and load tests were checked on one RV2. Not every individual change has been tested |
| `patches/1-wifi` | Eight `mmc: sdhci-of-k1` fixes, written by Long Wan and Yixun Lan and posted by Yixun Lan, and our own change that enables the onboard Wi-Fi | Yes |
| `patches/2-gpu` | Seven SpacemiT power domain and PowerVR GPU patches posted to the mailing lists, and our own change that keeps the GPU disabled on the RV2 | **GPU operation is untested, so the GPU is kept disabled** |
| `patches/3-thermal` | Slows the CPUs down at 80 °C and keeps the supply shared by both CPU clusters at 1.05 V | Yes, as a device tree change |
| `auto/kernel-local` | Configuration changes. The SpacemiT power domain driver is enabled, vectorized user copies are turned off (they are reported to corrupt data on the K1), and the CMA area is set to 128 MB | Yes, except for the operation of the power domain driver and the 128 MB CMA area, which are untested |

Patches in `patches/` written by others keep their original authors. `omni-on-7.3.11.patch.zst` is a single combined diff and does not carry the individual author names.

The spec file is changed to keep BTF and to strip DWARF debug information from the modules. The Wi-Fi firmware is not included in this repository.

### Version numbers

For example, `7.3.11-301.daisy19.1.fc45` means the first daisy19 build based on Fedora's `7.3.11-300.fc45`. The Fedora release number is raised by one so that the package is treated as newer than the original.

### Scripts

- `auto/prepare.py` checks the Fedora signature of the source package, applies the patches and writes the spec file. Individual patches that are already included are skipped. It stops if any other patch does not apply. Only the Linux 7.3 series is supported, and it also stops on any other series.
- `auto/build.sh` builds the packages in a podman container. This is a cross build on an x86_64 PC.
- `auto/check.sh` checks the finished packages.
- `auto/nightly.sh` looks for a new Fedora 45 kernel and runs the steps above in order. It does not publish or install anything.

The kernel configuration starts from the Omni configuration (`omni-configs-7.3.5.tar.zst`). `merge-config.py` adds the options that exist only on the Fedora side, and `auto/kernel-local` is applied last. `config-rv2.3` is the reference used by the checks.

The procedure for creating the `rv2kb` container image is not complete yet. `auto/ctr-setup.sh` is one part of it and installs the required packages inside the container. For this reason, the packages cannot be built from this repository alone. The automatic run from finding a new version to checking the packages has not been tested end to end yet.

### License

GPL-2.0-only, the same as the Linux kernel. The full text is in `COPYING`. Where a file has its own SPDX identifier, that identifier applies.
