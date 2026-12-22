# 영어 카드 텍스트 번역 지침 (tools/texts_en.json)

사용자 결정 2026-12-22: 카드 DB 영어판도 우리가 번역한다. 용어는 공식 영어판(ENGLISH EDITION Rule Guide -Glossary-, 2021)을 따른다.
번역은 일본어 원문(lang/ja/wixoss.db)에서 한다. 한국어판(tools/texts_ko.json)은 뜻 확인용으로만 본다.
이 문서는 번역 에이전트가 읽는 기준이다. 아래에 없는 말을 새로 정하면 「정한 것」에 한 줄 덧붙인다.

## 파일 형식

`tools/texts_en.json`: `{"<cid>": {"name": ..., "ability": ..., "life_burst": ...}}` (texts_ko.json과 같다, git에 넣지 않는다)

- `ability`: 일본어 능력 줄(strings kind 0)을 **같은 순서·같은 줄 수**로 `\n`으로 잇는다. 줄을 합치거나 나누지 않는다.
- `life_burst`: 라이프 버스트 본문(kind 2, 아이콘 없이 본문만). 없으면 칸을 뺀다.
- 카드별 선택지 문자열(tools/strings.json의 `ja` 목록)이 있으면 같은 길이의 `en` 목록을 넣는다.
- 아이콘 코드는 `tools/icon_codes_en.json`의 오른쪽 값만 쓴다(【Enter】【Auto】【Constant】【Action】《1/Turn》《White》《Colorless×1》《Coin》《Down》 등). 수 붙은 색은 `《Red×2》`.
- 원문에 있는 괄호 설명문(リマインダー)도 번역한다. 괄호는 반각 `( )`.

## 용어 (공식 용어집)

| 일본어 | 영어 |
|---|---|
| ルリグ / センタールリグ / アシストルリグ | LRIG / Center LRIG / Assist LRIG |
| シグニ | SIGNI (단수·복수 같다) |
| スペル / アーツ / ピース / キー / レゾナ / クラフト | spell / ARTS / PIECE / KEY / Resona / Craft |
| ライフクロス | Life Cloth |
| ライフバースト | Life Burst |
| エナゾーン / エナ | Ener Zone / Ener |
| トラッシュ / ルリグトラッシュ | trash / LRIG Trash |
| デッキ / メインデッキ / ルリグデッキ | deck / main deck / LRIG Deck |
| チェックゾーン / シグニゾーン / ルリグゾーン | Check Zone / SIGNI Zone / LRIG Zone |
| 場 | field |
| 手札 | hand |
| パワー / レベル / リミット / クラス / ルリグタイプ | power / level / limit / class / LRIG type |
| バニッシュ | banish |
| クラッシュ | crush |
| ダウン / アップ / 凍結 | down / up / freeze(상태는 frozen) |
| グロウ / グロウコスト | grow / grow cost |
| ガード | Guard (키워드면 【Guard】) |
| アタック / バトル / ダメージ | attack / battle / damage |
| エナチャージＮ | 【Ener Charge N】 |
| ターン１回 / ゲーム１回 | 《1/Turn》 / 《1/Game》 |
| 使用タイミング / メインフェイズ / アタックフェイズ / スペルカットイン | use timing / main phase / attack phase / Spell Cut-In |
| ルール処理 | rule-based action |
| 公開する / 見る / 探す | reveal / look at / search |
| 捨てる / 引く / シャッフル | discard / draw / shuffle |

## 키워드(공식 용어집에 있는 것 → 없는 것)

【Lancer】 【S Lancer】 【Double Crush】 【Triple Crush】 【Assassin】 【Shadow】 【Charm】 【Multi Ener】 【Team】
(이하 우리가 정함) 【Virus】 【Acce】 【Gate】 【Trap】 【Magic Box】 【Soul】 【Seed】 【LRIG Barrier】 【SIGNI Barrier】
【Shoot】 【Limit Upper】 【Beat】 【Song Fragment】 【Decore】 【Chain】 【Dream Team】 【Harmony】 【Rise】 【Layer】 【Ride】
【Use Condition】 【Appearance Condition】, 絆 = Bond(【Bond Auto】), エクシードＮ = Exceed N, ベット = Bet, アンコール = Encore,
リコレクト = Recollect, ヘブン = Heaven, サーバント = Servant.
괄호 조건이 붙은 키워드: `【ランサー（パワー5000以下のシグニ）】` → `【Lancer (SIGNI with power 5000 or less)】`.

## 문장 틀 (같은 일본어는 같은 영어로)

| 일본어 | 영어 |
|---|---|
| 対戦相手のシグニ１体を対象とし、それをバニッシュする。 | Target 1 of your opponent's SIGNI. Banish it. |
| 対戦相手のパワー10000以下のシグニ１体を対象とし、 | Target 1 of your opponent's SIGNI with power 10000 or less. |
| 対戦相手のシグニを２体まで対象とし、 | Target up to 2 of your opponent's SIGNI. |
| あなたのシグニ１体を対象とし、ターン終了時まで、それのパワーを＋5000する。 | Target 1 of your SIGNI. Until end of turn, it gets +5000 power. |
| それのパワーを－3000する | it gets −3000 power (마이너스는 U+2212 「−」) |
| このシグニのパワーは＋3000される / のパワーを＋3000する | this SIGNI gets +3000 power |
| このシグニの基本パワーは12000になる | this SIGNI's base power becomes 12000 |
| ターン終了時まで / このターン / 次の対戦相手のターン終了時まで | until end of turn / this turn / until the end of your opponent's next turn |
| そうした場合、 | If you do, |
| カードを２枚引く。 | Draw 2 cards. (1장이면 Draw a card.) |
| 対戦相手は手札を１枚捨てる。 | Your opponent discards 1 card. |
| 手札を１枚捨ててもよい。 | You may discard 1 card. |
| このシグニがアタックしたとき、 | When this SIGNI attacks, |
| このシグニがバニッシュされたとき、 | When this SIGNI is banished, |
| あなたのアタックフェイズ開始時、 | At the beginning of your attack phase, |
| あなたのターン終了時、 | At the end of your turn, |
| あなたのターンの間、 / 対戦相手のターンの間、 | During your turn, / During your opponent's turn, |
| 〜かぎり、 | As long as 〜, |
| 〜場合、 | If 〜, |
| あなたのデッキの上からカードを３枚見る。その中から〜を１枚まで公開し手札に加え、残りを好きな順番でデッキの一番下に置く。 | Look at the top 3 cards of your deck. Reveal up to 1 〜 from among them and add it to your hand, and put the rest on the bottom of your deck in any order. |
| あなたのデッキから〜を１枚探して公開し手札に加え、デッキをシャッフルする。 | Search your deck for 1 〜, reveal it, add it to your hand, and shuffle your deck. |
| あなたのデッキの一番上を公開する。 | Reveal the top card of your deck. |
| それを手札に加える / 手札に戻す / 場に出す / トラッシュに置く / エナゾーンに置く / デッキの一番下に置く | add it to your hand / return it to its owner's hand / put it onto the field / put it into the trash / put it into the Ener Zone / put it on the bottom of the deck |
| それをダウンする / ダウンし凍結する / 凍結する | down it / down and freeze it / freeze it |
| 以下の２つから１つを選ぶ。 / どちらか１つを選ぶ。 / 以下の３つから２つまで選ぶ。 | Choose 1 of the following 2. / Choose one. / Choose up to 2 of the following 3. |
| ①〜 ②〜 | ① 〜 ② 〜 (번호 뒤 한 칸) |
| 「【常】：〜」を得る | gains "【Constant】: 〜" |
| それは能力を失う | it loses its abilities |
| アタックできない / 【ガード】ができない | cannot attack / cannot 【Guard】 |
| 《無》を支払ってもよい | you may pay 《Colorless》 |
| 代わりにダメージを受けない | you take no damage instead |
| そのアタックを無効にする | negate that attack |
| 効果を打ち消す | cancel its effect |
| 対戦相手の手札を１枚見ないで選び、捨てさせる。 | Choose 1 card from your opponent's hand without looking, and they discard it. |
| ライフクロスを１枚クラッシュする | crush 1 Life Cloth |
| デッキの一番上のカードをライフクロスに加える | add the top card of your deck to Life Cloth |
| このゲームの間 | for the rest of the game |
| （パワーが０以下のシグニはルールによってバニッシュされる） | (SIGNI with 0 or less power are banished by rule-based action) |

능력 줄의 아이콘 뒤 「：」는 `: `(반각 + 한 칸). 예: `【Auto】《1/Turn》: When this SIGNI attacks, draw a card.`
코스트 줄: `【Action】《Red》《Red》 Discard 1 red SIGNI: ...` (코스트와 본문 사이는 `: `).

## 이름

- 카드 이름은 영어권 커뮤니티(WIXOSS Wiki) 관례를 따른다: `太陽の巫女　タマヨリヒメ` → `Tamayorihime, Miko of the Sun` (이름, 칭호).
  시그니의 `コードアンチ　ヴィマナ`형은 `Code Anti Vimana`(접두어는 뜻이 아니라 공식 로마자 표기).
- 루리그 이름은 로마자: タマ=Tama, ピルルク=Piruluk, 緑姫=Midoriko, 花代=Hanayo, ウリス=Ulith, イオナ=Iona, ユヅキ=Yuzuki,
  リメンバ=Remember, エルドラ=Eldora, ミルルン=Mirurun, アイヤイ=Aiyai, ウムル=Umr, タウィル=Tawil, ミュウ=Myu, アン=Ann.
  원래 철자가 알려진 이름(크툴루 신화·신화·역사 인물·실재하는 사물)은 그 철자.
  위키 관례 이름을 확실히 알면 그것을 쓴다. 모르면 헵번식 로마자.
- 본문의 《カード名》은 그 카드의 영어 이름과 글자까지 같게. 아직 번역되지 않은 카드면 이 규칙으로 정해 같은 묶음 안에서 맞추고, 보고에 적는다.
- ＜クラス＞는 `<Class>`로 쓰고, 이름은 lang/en/strings.conf의 클래스 이름과 같게(예: ＜天使＞ → `<Angel>`).
- 色: 白=white, 赤=red, 青=blue, 緑=green, 黒=black, 無色=colorless (문장 속 소문자).

## 정한 것

- 2026-12-22 아이콘 코드는 【】·《》 괄호를 그대로 쓴다(icon_codes_en.json). 그림이 없는 곳에서도 일반 괄호와 섞이지 않게.
- 2026-12-22 (WX01 시범) 레벨 조건은 파워와 같은 틀: `SIGNI with level 2 or less` / `your opponent's SIGNI with level 3 or less`. 딱 맞는 레벨은 `level 1 SIGNI`.
- 영문 이니셜 이름의 ・는 마침표: `Code Art A.S.M`. 전각 영문(ＳＮＡＴＣＨＥＲ)은 반각으로.
- その後、= `Then,` / 〜場合にしか使用できない = `You can only use this card if 〜` / グロウフェイズをスキップする = `Skip your grow phase.`
- 코스트의 手札を１枚捨てる = `Discard 1 card from your hand` / 手札から〜を１枚捨てる = `Discard 1 〜 from your hand`
- （それは次のアップフェイズにアップしない） = `(It does not up during the next up phase)` (복수면 They do not)
- あなたのデッキの一番上のカードをエナゾーンに置く = `Put the top card of your deck into your Ener Zone.`
- 対戦相手のライフクロス１枚をクラッシュする = `Crush 1 of your opponent's Life Cloth.`
- 手札が対戦相手より多いかぎり = `As long as you have more cards in your hand than your opponent has,`
- 시그니 칭호(접두어): 羅石 Natural Stone · 羅植 Natural Plant · 羅輝石 Natural Pyroxene(羅〜 = Natural 〜) · 幻水 Water Phantom · 幻獣 Phantom Beast · 幻獣神 Phantom Beast Deity ·
  小砲 Small Gun · 弩砲 Ballista · 轟砲 Roaring Gun · 爆砲 Explosive Gun · 極剣 Ultimate Sword · 極盾 Ultimate Shield · 大盾 Large Shield · 出弓 Shooting Bow · コードアート Code Art
- 루리그 칭호: 〜の巫女 タマヨリヒメ = `Tamayorihime, Miko of 〜` / 花代・壱·爾·参·肆 = `Hanayo-One·Two·Three·Four`(爾改 = Two Kai) / 〜型〜娘 緑姫 = `Midoriko, Type 〜 〜` / コード ピルルク・Α = `Code Piruluk Alpha`
