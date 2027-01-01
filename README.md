# daisy19 kernel for Orange Pi RV2 (unofficial)

Fedora kernels rebuilt for the Orange Pi RV2 (SpacemiT K1, riscv64), with patches that are not in Fedora yet.
This is not an official Fedora product. Only Fedora is supported. Maintainer: Minori Ikeda.

日本語の説明は後半にあります。

## Status (2027-01-02)

No package has been released yet. The patches and the scripts are here first.
An earlier build with the same Wi-Fi and GPU patches (7.3.11-300.rv2.3) is running on one Orange Pi RV2 (8 GB).
The thermal changes were tested on that board as a device tree change. They have not been built into a package yet.

## What is added to the Fedora kernel

| Directory / file | Content | Tested on the board |
|---|---|---|
| `omni-on-7.3.11.patch.zst` | Changes of the Fedora RISC-V Omni kernel 7.3.5-300.0, moved to 7.3.11 | yes |
| `patches/1-wifi` | `mmc: sdhci-of-k1` series posted by Yixun Lan, and the onboard Wi-Fi | yes |
| `patches/2-gpu` | SpacemiT power domain and PowerVR GPU patches posted to the mailing lists | **no, the GPU is kept disabled** |
| `patches/3-thermal` | Slows the CPUs down at 80 degrees C and keeps their shared supply at 1.05 V | yes, as a device tree change |
| `auto/kernel-local` | Configuration: vectorized user copies off, 128 MB CMA area | copies: yes, CMA: no |

Patches written by others keep their original author.

## Version numbers

`7.3.12-301.daisy19.1.fc45` is the first daisy19 build of Fedora's `7.3.12-300.fc45`.
The Fedora release number is raised by one so that the package sorts after the original.

## Scripts

- `auto/prepare.py` checks the Fedora signature of the source package, applies the patches and writes the spec file. It stops if a patch does not apply.
- `auto/build.sh` builds the packages in a podman container (cross build on x86_64).
- `auto/check.sh` checks the finished packages.
- `auto/nightly.sh` looks for a new Fedora 45 kernel and runs the steps above. It never publishes or installs anything.

## License

GPL-2.0-only, the same as the Linux kernel. See `COPYING`.

---

# Orange Pi RV2 用 daisy19 カーネル (非公式)

Fedora のカーネルに、Orange Pi RV2 (SpacemiT K1、riscv64) 用のまだ Fedora に入っていない修正を加えたものです。
Fedora の公式品ではありません。対応するのは Fedora だけです。作成者: Minori Ikeda

## 状態 (2027-01-02)

パッケージはまだ公開していません。先にパッチとスクリプトを置いています。
同じ Wi-Fi と GPU のパッチを入れた以前のビルド (7.3.11-300.rv2.3) が、Orange Pi RV2 (8 GB) 1 台で動いています。
熱対策はデバイスツリーの変更として実機で試しました。パッケージに組み込んだ形ではまだビルドしていません。

## 加えているもの

- Fedora RISC-V Omni カーネル 7.3.5-300.0 の変更
- 内蔵 Wi-Fi を使うための修正 (Yixun Lan 氏が投稿したもの)
- GPU と電源管理のパッチ。**実機では未確認で、GPU は無効のままです**
- 80℃ で CPU を減速し、CPU の電源を 1.05V に保つ変更
- 設定の変更。ベクトル命令によるユーザー空間とのコピーを止め、CMA 領域を 128 MB にします (128 MB は実機で未確認)

ほかの方が書いたパッチの作者名は、元のまま残しています。

## ライセンス

Linux カーネルと同じ GPL-2.0-only です。`COPYING` をご覧ください。
