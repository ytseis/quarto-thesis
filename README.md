# quarto-thesis

Quarto Bookで学位論文を執筆し、HTML、PDF、DOCXで出力するためのテンプレート。
PDFはTypstで組版される。

- 出力の例：
  - [HTML](https://ytseis.github.io/quarto-thesis/)
  - [PDF](https://ytseis.github.io/quarto-thesis/thesis.pdf)
  - [DOCX](https://ytseis.github.io/quarto-thesis/thesis.docx)（ダウンロードされます）

## 更新履歴

### 2026-12-10 (v0.2.2)

- `quarto update extension`による拡張の更新方法を追加。

### 2026-12-10 (v0.2.1)

- `_quarto.yml`を更新。

### 2026-12-09 (v0.2.0)

- PDFの和文と欧文の文字サイズを個別に調整できる`font-scale`を追加。
- Typst用のpreambleを追加。

### 2026-12-07

- `quarto use template ytseis/quarto-thesis`による導入に対応。
- 英文中心の中表紙（`enen`）で、論文種別の和文併記を削除。

### 2026-12-05

- 初版（v0.1.0）を追加。

## 環境

- Ubuntu 24.04.5 LTS
- Quarto 1.11.9
- Typst 0.15.1
- Python 3.12.3

## 使い方

### Quartoの導入

Quartoの導入方法は[公式サイト](https://quarto.org/docs/get-started/)を参照されたい。
Linuxの場合は

```sh
dpkg --print-architecture
```

が`amd64`の場合は`quarto-1.11.9-linux-amd64.deb`、`arm64`の場合は`quarto-1.11.9-linux-arm64.deb`をダウンロードし、ファイルのあるディレクトリで次を実行する。

```sh
sudo apt install ./quarto-1.11.9-linux-amd64.deb
# あるいは
# sudo apt install ./quarto-1.11.9-linux-arm64.deb

# versionの確認
quarto --version
quarto typst --version
```

### 本テンプレートの導入

以下を実行して、必要なファイルを用意する。

```sh
quarto use template ytseis/quarto-thesis
```

`_quarto.yml`と`_metadata.yml`を編集し、本文は`chapters/*.qmd`に記述する。
HTML、PDF、DOCXをまとめて出力する場合は`quarto render`。
それぞれ個別に出力する場合は次のコマンドを実行する。

```sh
quarto render --to quarto-thesis-html
quarto render --to quarto-thesis-typst
quarto render --to quarto-thesis-docx
```

出力は`_book/`に生成される。
詳しい使い方は<https://ytseis.github.io/quarto-thesis/chapters/how-to-use.html>か[本文](_book/thesis.pdf)の第2章を参照されたい。

数式はLaTeXで書けるが、Typstを使用したい場合は[quarto-typst-render](https://github.com/mcanouil/quarto-typst-render)を導入し、`_quarto.yml`の以下の設定を有効にする。

```sh
quarto add mcanouil/quarto-typst-render@0.23.0
```

```yaml:_quarto.yml
format:
  quarto-thesis-typst:
    filters:
      - typst-render
    extensions:
      typst-render:
        math: typst
thesis-typst-math: true
```

数式で使うマクロなど、Typstの関数の定義は、`thesis-typst-preamble`にTypstファイルを指定して読み込める。
`preamble.typ`には例として、ベクトルを太字にする`vb`関数を定義している。
PDFではヘッダーへ挿入し、HTML・Wordでは`thesis-typst-math: true`による数式変換時に使用する。

```yaml
thesis-typst-preamble: preamble.typ
```

本テンプレートをアップデートする場合は、以下を実行することで、`_extensions/ytseis/quarto-thesis`の内容を更新できる。
`_quarto.yml`などの変更は、必要に応じて手動で反映する。

```sh
quarto update extension ytseis/quarto-thesis
```

## ライセンス

本テンプレート（`quarto-thesis`）の自作部分は[MIT ライセンス](LICENSE)で公開する。
同梱する第三者の素材には、それぞれのライセンスが適用される。

`_extensions/ytseis/quarto-thesis/docx/reference.docx`はPandocの既定の参照文書を改変したものである。
この参照文書と、サンプル`_book/thesis.docx`に含まれるPandoc由来の部分は、GPL v2以降で配布する。

- [著作権表示・改変内容](_extensions/ytseis/quarto-thesis/docx/NOTICE.txt)
- [GPL v2 本文](_extensions/ytseis/quarto-thesis/docx/COPYING.GPL-2.0.txt)
- [公開サンプルの対応ソース](https://ytseis.github.io/quarto-thesis/docx-source.tar.gz)

Typst出力用に、Quarto同梱の[Orange Book](https://github.com/quarto-ext/orange-book)拡張から、MITライセンスのファイルを同梱している。

- [対象ファイルと出典](_extensions/ytseis/quarto-thesis/UPSTREAM.md)
- [Orange Book の MIT ライセンス本文](_extensions/ytseis/quarto-thesis/LICENSE-orange-book)
