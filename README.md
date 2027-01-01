# daisy19 kernel for Orange Pi RV2

[日本語](#日本語) | [English](#english)

## 日本語

Fedora のカーネルに、Orange Pi RV2 (SpacemiT K1、riscv64) 用の修正を加えて作り直したものです。修正の多くは、まだ Fedora に入っていません。

これは非公式のカーネルで、Fedora の公式品ではありません。対応するのは Fedora だけです。作成者は Minori Ikeda です。

### 状態 (2027-01-02)

パッケージはまだ公開していません。先にパッチとスクリプトを置いています。

同じ Wi-Fi と GPU のパッチを入れた以前のビルド (7.3.11-300.rv2.3) が、Orange Pi RV2 (8 GB) 1 台で動いています。熱対策は、デバイスツリーの変更として同じ機械で試しました。パッケージに組み込んだ形では、まだビルドしていません。

### Fedora のカーネルに加えているもの

| 場所 | 内容 | 実機での確認 |
|---|---|---|
| `omni-on-7.3.11.patch.zst` | Fedora RISC-V Omni カーネル 7.3.5-300.0 の変更を 7.3.11 に移したもの | 済み |
| `patches/1-wifi` | Yixun Lan 氏が投稿した `mmc: sdhci-of-k1` の修正と、内蔵 Wi-Fi の有効化 | 済み |
| `patches/2-gpu` | メーリングリストに投稿された、SpacemiT の電源管理と PowerVR GPU のパッチ | **未確認。GPU は無効のままです** |
| `patches/3-thermal` | 80℃ で CPU を減速し、2 つの CPU クラスタが共有する電源を 1.05 V に保つ変更 | デバイスツリーの変更として済み |
| `auto/kernel-local` | 設定の変更。ベクトル命令によるユーザー空間とのコピーを止め、CMA 領域を 128 MB にします | コピーの設定は済み、CMA は未確認 |

ほかの方が書いたパッチの作者名は、元のまま残しています。

### 版番号

`7.3.12-301.daisy19.1.fc45` は、Fedora の `7.3.12-300.fc45` をもとにした 1 回目の daisy19 ビルドという意味です。元のパッケージより新しいと判定されるように、Fedora の番号に 1 を足しています。

### スクリプト

- `auto/prepare.py` は、ソースパッケージの Fedora の署名を確かめ、パッチを当てて spec ファイルを作ります。当たらないパッチがあれば止まります。
- `auto/build.sh` は、podman のコンテナの中でパッケージを作ります。x86_64 の PC でのクロスビルドです。
- `auto/check.sh` は、できたパッケージを検査します。
- `auto/nightly.sh` は、Fedora 45 の新しいカーネルを探し、上の手順を順に実行します。公開やインストールはしません。

### ライセンス

Linux カーネルと同じ GPL-2.0-only です。全文は `COPYING` にあります。

## English

These are Fedora kernels rebuilt for the Orange Pi RV2 (SpacemiT K1, riscv64) with additional patches. Most of the patches are not in Fedora yet.

This is an unofficial kernel, not an official Fedora product. Only Fedora is supported. The maintainer is Minori Ikeda.

### Status (2027-01-02)

No package has been released yet. The patches and the scripts are published first.

An earlier build with the same Wi-Fi and GPU patches (7.3.11-300.rv2.3) is running on one Orange Pi RV2 (8 GB). The thermal changes were tested on the same board as a device tree change. They have not been built into a package yet.

### What is added to the Fedora kernel

| Location | Content | Tested on the board |
|---|---|---|
| `omni-on-7.3.11.patch.zst` | Changes of the Fedora RISC-V Omni kernel 7.3.5-300.0, moved to 7.3.11 | Yes |
| `patches/1-wifi` | The `mmc: sdhci-of-k1` fixes posted by Yixun Lan, and the onboard Wi-Fi | Yes |
| `patches/2-gpu` | SpacemiT power domain and PowerVR GPU patches posted to the mailing lists | **No. The GPU is kept disabled** |
| `patches/3-thermal` | Slows the CPUs down at 80 degrees C and keeps the supply shared by both CPU clusters at 1.05 V | Yes, as a device tree change |
| `auto/kernel-local` | Configuration changes. Vectorized user copies are turned off and the CMA area is set to 128 MB | Copy setting: yes. CMA: no |

Patches written by others keep their original author.

### Version numbers

`7.3.12-301.daisy19.1.fc45` means the first daisy19 build based on Fedora's `7.3.12-300.fc45`. The Fedora release number is raised by one so that the package is treated as newer than the original.

### Scripts

- `auto/prepare.py` checks the Fedora signature of the source package, applies the patches and writes the spec file. It stops if a patch does not apply.
- `auto/build.sh` builds the packages in a podman container. This is a cross build on an x86_64 PC.
- `auto/check.sh` checks the finished packages.
- `auto/nightly.sh` looks for a new Fedora 45 kernel and runs the steps above in order. It does not publish or install anything.

### License

GPL-2.0-only, the same as the Linux kernel. The full text is in `COPYING`.
