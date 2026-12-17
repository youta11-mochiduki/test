# 画面遷移図（業務ID：業務名）（サンプル）

## 画面遷移図

```dot
digraph {
    graph [charset="UTF-8", rankdir=TB, nodesep=0.45, ranksep=0.64, pad=0.12, bgcolor="white"]
    node [shape=box, style=filled, fillcolor="#ececff", color="#9370db", fontname="Meiryo", fontsize=13]
    edge [fontname="Meiryo", fontsize=12, color="#333333", arrowsize=0.75]
    Start [shape=point, width=0.23, color="#9370db", fillcolor="#9370db", label=""]
    End [shape=circle, label="A"]
    SC_A0101_01 [label="SC_A0101_01\nツアー検索画面"]
    SC_A0101_02 [label="SC_A0101_02\nツアー詳細画面"]
    SC_A0101_03 [label="SC_A0101_03\nツアー予約登録確認画面"]
    SC_A0101_04 [label="SC_A0101_04\nツアー予約登録完了画面"]
    SC_A9901_03 [label="SC_A9901_03\nエラー画面"]
    Choice [shape=diamond, label="", width=0.35, height=0.35, ordering=out]

    Start -> SC_A0101_01 [label=<<TABLE BORDER="0" CELLBORDER="0" CELLPADDING="6" CELLSPACING="0"><TR><TD ALIGN="LEFT">《「ツアー検索」ボタン押下》<BR ALIGN="LEFT"/>（CLP_A9901_11_01／ツアー検索画面表示処理）</TD></TR></TABLE>>]
    SC_A0101_01 -> SC_A0101_02 [label=<<TABLE BORDER="0" CELLBORDER="0" CELLPADDING="6" CELLSPACING="0"><TR><TD ALIGN="LEFT">《「ツアー名」リンク押下》<BR ALIGN="LEFT"/>（CLP_A0101_01_02／ツアー詳細取得処理）</TD></TR></TABLE>>]
    SC_A0101_02 -> SC_A0101_03 [label=<<TABLE BORDER="0" CELLBORDER="0" CELLPADDING="6" CELLSPACING="0"><TR><TD ALIGN="LEFT">《「予約する」ボタン押下》<BR ALIGN="LEFT"/>（CLP_A0101_02_01／ツアー予約登録確認）</TD></TR></TABLE>>]
    SC_A0101_03 -> Choice [label=<<TABLE BORDER="0" CELLBORDER="0" CELLPADDING="6" CELLSPACING="0"><TR><TD ALIGN="LEFT">《「OK」ボタン押下》<BR ALIGN="LEFT"/>（CLP_A0101_03_01／ツアー予約登録完了処理）</TD></TR></TABLE>>]
    Choice -> SC_A0101_04 [label=<<TABLE BORDER="0" CELLBORDER="0" CELLPADDING="6" CELLSPACING="0"><TR><TD>[予約登録可能の場合]</TD></TR></TABLE>>]
    Choice -> SC_A9901_03 [label=<<TABLE BORDER="0" CELLBORDER="0" CELLPADDING="6" CELLSPACING="0"><TR><TD>[予約登録不可能の場合]</TD></TR></TABLE>>]
    SC_A0101_04 -> End [label=<<TABLE BORDER="0" CELLBORDER="0" CELLPADDING="6" CELLSPACING="0"><TR><TD ALIGN="LEFT">《「メニュー」ボタン押下》<BR ALIGN="LEFT"/>（CLP_A0101_04_01／メニュー画面表示処理）</TD></TR></TABLE>>]
    SC_A0101_02 -> SC_A0101_01 [label=<<TABLE BORDER="0" CELLBORDER="0" CELLPADDING="6" CELLSPACING="0"><TR><TD>《「ツアー検索画面に戻る」ボタン押下》</TD></TR></TABLE>>, constraint=false]
    SC_A0101_03 -> SC_A0101_02 [label=<<TABLE BORDER="0" CELLBORDER="0" CELLPADDING="6" CELLSPACING="0"><TR><TD>《「ツアー詳細画面に戻る」ボタン押下》</TD></TR></TABLE>>, constraint=false]

    // 完了画面から検索画面への戻り線は、エラー分岐と交差しないよう左端を通す。
    ReturnTop [shape=point, label="", width=0.05, height=0.05, color="#333333", fillcolor="#333333", group=return]
    ReturnBottom [shape=point, label="", width=0.05, height=0.05, color="#333333", fillcolor="#333333", group=return]
    {rank=same; ReturnTop; SC_A0101_01}
    {rank=same; ReturnBottom; SC_A0101_04}
    ReturnTop -> SC_A0101_01:w
    ReturnTop -> ReturnBottom [dir=none, weight=20, xlabel=<<TABLE BORDER="0" CELLBORDER="0" CELLPADDING="6" CELLSPACING="0"><TR><TD>《「ツアー検索画面に戻る」ボタン押下》</TD></TR></TABLE>>]
    ReturnBottom -> SC_A0101_04:w [dir=none]
}
```

[凡例](../凡例/凡例.md)

## 備考
