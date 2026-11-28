# Inferno OS: Linux/amd64 ポート

[English](README.md) | 日本語

これは [inferno-os/inferno-os](https://github.com/inferno-os/inferno-os) のフォークで、
64 ビット Linux (amd64) をホスト OS として、その上のアプリケーション `emu` として
Inferno を動かせるようにしたものです。
インタプリタ、新規の JIT コンパイラ (`libinterp/comp-amd64.c`)、
X11 ウィンドウマネージャ、デバッガが動作します。

オリジナルの README は [`../README.md`](../README.md) にあり、変更していません。
このページが GitHub に表示されるのは、`.github/` に置いてあるためです。

## ブランチ

| ブランチ | 内容 |
| --- | --- |
| `amd64-port` | ポート本体。ここから始めてください。 |
| `upstream-fixes` | Inferno 本体(upstream)のバグ修正。upstream の master を土台にしていて、ポートとは独立しています。 |
| `master` | フォーク時点の upstream master。 |

ツリーを見ただけでは分からない事柄(たとえば、ソースが失われたために削除したバイナリ)は
[`../NOTES.amd64-port`](../NOTES.amd64-port) に書いてあります(英語)。

## ビルド

gcc、libc のヘッダ、X11 の開発ファイルが必要です
(Debian/Ubuntu: `gcc libc6-dev libx11-dev libxext-dev`)。

```sh
git clone --recurse-submodules -b amd64-port https://github.com/nobuyuki/inferno-os.git inferno-os
cd inferno-os
```

`libfreetype/libfreetype` は git サブモジュールです。`--recurse-submodules` を付けずに
clone した場合は `git submodule update --init` を実行してください。

`mkconfig` の `ROOT=` の行を、このディレクトリの絶対パスに書き換えます
(upstream の既定値は `/usr/inferno`)。その後:

```sh
export PATH=$PWD/Linux/amd64/bin:$PATH
./makemk.sh            # mk のブートストラップ
mk install             # emu、ライブラリ、ツール
cd appl && mk install  # 64 ビット .dis を dis64/ と acme64/ に生成
```

## 実行

```sh
emu -c1 -g1600x1000 wm/wm     # JIT 有効、グラフィカル
emu -c0 /dis/sh.dis           # インタプリタのみ
```

`emu-g` はグラフィックなしのビルドです。`emu` は標準入力が EOF になっても終了しないので、
スクリプトの最後には `shutdown -h` を入れてください。

## 知っておくべきこと

- **64 ビットの `.dis` ファイル。** ここでは Dis のワードが 64 ビット幅なので、64 ビットの
  `.dis` はツリー内の 32 ビット版と異なります(マジックナンバーが違います)。
  これらはビルド生成物でコミットしていません。`dis64/` と `acme64/` は gitignore されていて、
  64 ビット版 `emu` が `/dis` と `/acme` の上に bind します。
  追跡されている `dis/` は従来の 32 ビット版のままです。ビルド後に `cd appl && mk install` を
  実行しないと、`emu` が起動するプログラムがありません。
- **Limbo の `int` は 32 ビットのままです**(ワード内で符号拡張されます)。
- **C の `long` は 32 ビットです。** C のコードは `long` を `int` として定義してコンパイルします
  (Plan 9 自身の amd64 モデルと同じ)。`Linux/amd64/include/lib9.h` と `mkfiles/chklong` を
  参照してください。
- **ネイティブカーネル**(`os/pc` など)は amd64 へ移植していません。`utils/` のクロスコンパイラは
  amd64 ホストでビルドでき、386 ホストと同じ出力を得られます。そこで 32 ビットカーネルを
  ビルドするには `limbo -W 32` が必要です。

## 方針

このポートの目的は動態保全です。32 ビット Linux 上の `emu` で動いていたプログラムが、
現在の 64 ビット Linux でも同じ結果で動くことを目指しています。確認は主に、32 ビットの
基準環境とこの `emu` で同じコマンドを実行して出力を比較する方法で、JIT の有効・無効の
両方で行いました。性能改善は目的ではなく、対象は Linux/amd64 のみです。

## ライセンス

upstream と同じです。[`../NOTICE`](../NOTICE) を参照してください。
