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
- 2026-12-22 (WX02~06) 칭호 추가: 羅原 Natural Atom(羅原姫 Natural Atom Princess) · 幻水姫 Water Phantom Princess · 羅植姫 Natural Plant Princess · 幻竜 Phantom Dragon · 宝具 Treasure ·
  手剣 Hand Sword · 手弾 Hand Grenade · 苦無 Kunai · 罠砲 Trap Gun · 弩炎 Ballista Flame · 極/大/中/小 + 剣·槍·拳·壊 = Ultimate/Large/Medium/Small + Sword·Spear·Fist·Destruction ·
  鍵主 Key Lord · 永らえし者 the Enduring One. 코드 시리즈는 이름 앞에(Code Anti · Code Art · Code Maze · Code Labyrinth · Code Love Heart · Code Ancients).
- 수 접두어: フィア＝·ドライ＝·ツヴァイ＝·アイン＝ = `Vier=`·`Drei=`·`Zwei=`·`Ein=`(독일어). ウムル·タウィル의 ＝フェム·フィーラ·トレ·トヴォ·エット·ノル = Fem·Fyra·Tre·Två·Ett·Noll(스웨덴어). アン＝ファースト… = Ann=First….
  遊月・壱~伍 = `Yuzuki-One~Five`(花代와 같게), 〜/メイデン イオナ = `〜/Maiden Iona`, ミルルン・〜 = `Mirurun 〜`(SI 접두어 소리).
- 일본어 낱말 시그니는 소리(キジ=Kiji, ハチ=Hachi), 영어에서 온 말은 영어(イグル=Eagle). 한국어 지침과 같은 원칙.
- 【Grow】 줄: `【Grow】 <조건>`(쌍점 없이). エクシードＮ 코스트: `【Action】 Exceed 2: …`. カード名に《X》を含む = `has 《X》 in its card name`.
- アップ状態の = `upped` · 凍結状態の = `frozen` · 〜の効果を受けない = `are unaffected by the effects of 〜` · 正面 = `in front of` · 配置し直す = `rearrange` ·
  限定条件を無視して = `ignoring its limiting conditions` · コストを支払わずに = `without paying its cost` · 使用コストは《X》減る = `its use cost is reduced by 《X》` ·
  手札をすべて捨てる = `discard your entire hand` · 追加で１枚引く = `draw an additional card` · 他の＜X＞のシグニがあるかぎり = `As long as there is another <X> SIGNI on your field,` ·
  レベル４以上 = `level 4 or more` · ＜A＞か＜B＞のシグニ = `<A> or <B> SIGNI`(찾기는 `and/or`)
- 【チャーム】 설명문: `(A 【Charm】 is attached face down to a SIGNI, and each SIGNI can have only 1 【Charm】)`. 凍結 설명문: `(Frozen SIGNI do not up during the next up phase)`.
- 2026-12-22 (WX07~11) 칭호: 羅星 Natural Star(白羅星 White Natural Star, 羅星姫 Natural Star Princess) · 幻蟲 Phantom Insect(大幻蟲 Large, 黒幻蟲 Black) · 盾砲 Shield Gun · 巨弓 Giant Bow · 大爪 Large Claw ·
  甲冑 Armor · 篭手 Gauntlet · 原槍 Origin Spear · 壱ノ遊~肆ノ遊 First Play~Fourth Play(緑参ノ遊 Green Third Play, 肆ノ遊姫 Fourth Play Princess) · 破戒の〜 Sacrilege of 〜 · 堕落の〜 Fallen 〜 ·
  運命の左糸/右糸 Left/Right Thread of Fate · 復讐の左魔/右魔 Left/Right Demon of Vengeance · 破戒の左像 Left Statue of Sacrilege · 破滅の右像 Right Statue of Ruin · 少佐 Major · 大佐 Colonel ·
  タマヨリヒメ之参 Tamayorihime-Three · コードハート Code Heart(ブルーコードハート Blue Code Heart) · 레조나 칭호의 亜 = Sub-(白鎧亜 White Sub-Armor).
- 이름: ウトゥルス Utulus · クトガ Cthugha · ニャルラト Nyarlath · 〜オラ = 〜 Aura(Rose Aura·Oro Aura·Gold Aura) · アクティ〜 = Arcti〜(Arctiwolf·Arctix·Arctihare) · タイアイ Tigeye · キャッチャイ Catseye · コロカロ Cor Caro · ガンソード Gun Sword.
- 《ヘブン》したとき = `When 〜 achieves 《Heaven》,` · クロス状態のシグニ = `crossed SIGNI` · 《クロスアイコン》《X》の左/右 = `《Cross Icon》 Left of 《X》` / `Right of 《X》` ·
  ゲームから除外する = `Exclude 〜 from the game` · レゾナではない = `non-Resona` · 出現条件を無視して = `ignoring its Appearance Condition` · 能力を失い、新たに得られない = `loses its abilities and cannot gain new abilities` ·
  場に出たとき = `enters the field` · ダウン状態で場に出す = `put 〜 onto the field downed` · 対象の対戦相手のシグニ１体 = `1 target SIGNI of your opponent's`
- 아직 번역되지 않은 카드를 본문이 인용하면 그 이름을 그대로 쓰고, 그 카드를 번역할 때 같은 이름을 쓴다(합칠 때 check.py로 《》 인용을 카드 이름과 대조한다).
- 2026-12-22 (WX12~16) 칭호: 冥者 Wraith · 幻怪 Phantom Apparition(幻怪姫 … Princess) · 羅菌 Natural Bacteria · 超罠/大罠/中罠/小罠 Super/Large/Medium/Small Trap · 豪魔 Great Demon · 円卓 of the Round Table ·
  千夜の一夜~五夜 First~Fifth Night of the Thousand Nights · 〜の十勇 of the Ten Braves · 〜英の〜 = 〜 Wisdom … · 撃弩炎 Striking Ballista Flame · 轟炎/爆炎/小炎 Roaring/Explosive/Small Flame ·
  계급은 이름 앞(Colonel·Major·Captain·Lieutenant·Second Lieutenant·Sergeant·Corporal·Lance Corporal·Private First Class Flamethro) · 코드 시리즈 추가: Code Eat · Code Order · Code Castle · White Maze · Dark Art.
  기호 이름은 기호를 반각으로 남긴다(≡Sirius≡, #Pascal#, †Yo-Yo†, §S Ant§).
- 키워드 문장: ベット― = `Bet—《Coin》` · ベットしていた場合 = `If you bet,` · コイン技 이름은 코인 앞(`【Action】 Honest 《Coin》:`) · 感染状態 = `infected` · 【ウィルス】を取り除く = `remove 【Virus】` ·
  【トラップ】として設置 = `set 〜 as a 【Trap】 in your SIGNI Zone` · アクセされている = `with an 【Acce】 attached` · 〜をそれの【アクセ】にする = `attach 〜 to it as an 【Acce】` ·
  【ライズ】 줄 = `【Rise】 Put on top of 〜`(쌍점 없이) · ライズされたとき = `When a SIGNI rises on top of this SIGNI,` · 英知＝N = `Wisdom=N` · アンコール = `Encore −《X》` ·
  可能ならばアタックしなければならない = `must attack if able`
- 2026-12-22 (WX17~22) 칭호: 〜之遊 = 〜 Play(死之遊 Death · 異血之遊 Strange Blood · 惨之遊 Misery · 似之遊 Mimic) · 伍ノ遊姫王 Fifth Play Princess King · 中悪 Middle Evil · 神罠 Divine Trap · 中盾 Medium Shield ·
  特大幻蟲 Extra-Large Phantom Insect · 色+칭호(青幻水 Blue Water Phantom, 赤羅星 Red Natural Star) · 〜し使 = the 〜 Messenger(リワト＝ Riwato=) · 〜し者 = the 〜 One · 〜の鍵主 = Key Lord of 〜 ·
  코드 시리즈 추가: Code Accel · Code Delicious. フンフ＝ = `Fünf=`. 삼국지 이름은 병음(Lu Bu, Dong Zhuo, Meng Huo).
- 이름: シャボン・〜 = `Shabon 〜`(Shabon Sudden·Summon·Wave·Succeed) · カーニバル ―Ｘ― = `Carnival —X—`(em dash) · サーバント ＺＥＲＯ = `Servant ZERO` · 【貯菌】 = 【Stored Germ】.
- ドライブ状態 = `Drive state` · 表記されているパワー = `printed power` · 中央のシグニゾーン = `center SIGNI Zone` · 《コインアイコン》を得る = `Gain 《Coin》` · 【英知】能力 = `【Wisdom】 ability`
- 2026-12-22 (WX24) 칭호: 魔 = Devil(凶魔 Wicked Devil · 聖魔 Holy Devil · 蒼魔 Azure Devil · 紅魔 Crimson Devil · 翠魔 Jade Devil, 〜姫 = 〜 Princess) · 聖天 Holy Heaven · 聖将 Holy General · 聖英 Holy Wisdom ·
  美 = Beauty(翠美 Jade · 紅美 Crimson · 聖美 Holy) · 翠 = Jade · 蒼 = Azure · 装 = Armament(小/中/大装 Small/Medium/Large Armament) · 闘 = Battle(幻闘竜 Phantom Battle Dragon · 幻闘獣 Phantom Battle Beast · 羅闘石 Natural Battle Stone) ·
  //メモリア = `//Memoria` · //フェゾーネ = `//Fesone` · コードエレキ Code Elec · コードラビラント Code Labyrinthe(コードラビリンス Code Labyrinth과 다름) · ロストコード・ピルルク Lost Code Piruluk · 占星術の巫女 Miko of the Astrological Arts.
- 이름 붙은 능력(《ゲーム１回》 등): `【Action】《1/Game》 Hope 《White×0》:` — 코스트가 글이면 이름 뒤에 ` — `(`Desire — Put 1 SIGNI …:`). リコレクト: `《Recollect Icon》[4 or more] Additionally, …`(代わりに면 Instead).
  『』는 `"`로. 【シャドウ（X）】 = `【Shadow (X)】`.
- 2026-12-22 (WX25) 블루 아카이브: 학생 이름은 성 먼저(일본어 카드명·블루 아카이브 글로벌판 순서), 긴 모음은 글로벌판처럼(Takanashi Hoshino, Hayase Yuuka, Tendou Aris). 의상은 괄호(水着 Swimsuit · 正月 New Year · ドレス Dress · 体操服 Track · メイド Maid · ガイド Guide · 温泉 Hot Spring · バニーガール Bunny Girl).
  雷ちゃん = Ikazuchi-chan. 絆を獲得する = `Gain a Bond with 1 student of your choice.`
- 칭호: 凶 = Wicked(凶魔 Wicked Devil · 凶美 Wicked Beauty · 凶天 Wicked Angel · 凶将 Wicked General) · 紅天/翠天 Crimson/Jade Heaven · 〜将 = 〜 General · 幻闘蟲 Phantom Battle Insect · 羅闘星 Natural Battle Star ·
  紡ぎし扉 the Spun Door · 冒険の鍵主 Key Lord of Adventure · 閻魔姫 Enma Princess · 爆左砲/爆右砲 Explosive Left/Right Gun · ララ・ルー = `Lala-Ru`(classes.json과 같게) · 코드 시리즈 추가: Code Palace · Code Heat · Code Old · Code Ride · Code Antique(Code Anti와 다름).
- ブースト― = `Boost—《X》` · ブーストしていた場合 = `If you boosted,` · 覚醒状態 = `awakened` · 共通するクラス/色を持たない = `does not share a class/color with` · 【みこみこ親衛隊】 = 【Mikomiko Royal Guard】
- 2026-12-23 (WX26·WXEX·WXDi-P00~03) 니지산지·프리오케 사람 이름도 일본어 순서(성 먼저). 의상: ちびキャラ (Chibi) · 私服 (Casual). さん = `-san`. コード２４３４ = `Code 2434`. レイラ = `Layla`(classes.json).
  칭호: 〜へ一歩/前進/飛翔 = `One Step Toward / Advance Toward / Soaring Toward 〜` · 〜型開 = Type 〜 Bloom · 准尉 Warrant Officer · 通信兵 Signalman · 透天 Clear Heaven · 〜し者/〜し使 = the 〜 One / the 〜 Messenger ·
  코드 시리즈 추가: Code Drift · Code Happy · Code Drive · Code Labyrint(コードラビリント, Labyrinth·Labyrinthe와 다름).
- 팀: 【チーム】＜X＞ = `【Team】 <X>`(うちゅうのはじまり = <Uchu no Hajimari>). 【使用条件】 줄 = `【Use Condition】 <조건>`(쌍점 없이). 【コンバート《X》】 = `【Convert 《X》】`. チアガール = `Cheerleader` · 傀儡状態 = `puppet`.
- 2026-12-23 (WXDi-P04~16) 루리그 타입 이름은 classes.json대로: 夢限 = Mugen(夢限 -Q- = `Mugen -Q-`, 이름 속에서도. 주문 「夢限の最果」 Edge of Infinite Dreams만 뜻) · エクス = Exe · ハイティ = Highty.
  //ディソナ = `//Dissona` · //メモリア·//フェゾーネ·//THE DOOR는 `Name//Suffix, Title` · 解放者/闘争者/防衛者 = `Liberator/Struggler/Defender `(이름 앞) · 電音部 = `Den-On-Bu `(이름 앞, 사람 이름은 성 먼저) ·
  プリパラアイドル = `, PriPara Idol` · 〜の一歩 = One Step of 〜 · 〜へ前進 = Advance Toward 〜 · ν = Nu(Mark Nu) · Dr.タマゴ = `Dr. Tamago` · 【ハスターリク】 = 【Hastalik】 · ＜きゅるきゅるーん☆＞ = <Kyurukyurun☆> · ＜夢限少女＞ = <Mugen Shoujo>.
- 種類 = 카드명이 다른 것: `N or more <X> SIGNI with different names`. 「それぞれ共通する色を持つ」 = `that all share a common color`(WDK10-008 FAQ 2, 10장 모두가 공통으로 가진 색이 있다).
- 覚醒する = `awakens`, 설명문 `(When a SIGNI awakens, it remains awakened as long as it is on the field)`. 【ソウル】にする = `attach … to it as its 【Soul】`.
- 2026-12-23 (키: WXK·WDK) 魔海/魔界 = `of the Devil Sea` / `of the Devil World` · 炎魔の〜 = `〜 of the Flame Devil`(Agni, Running Ox of the Flame Devil) · 紅蓮の使い魔 = `Familiar of the Crimson Lotus` ·
  舞姫 = Dancing Princess · 奏でし者 = the Performing One · 極装 Ultimate Armament · 〜書 = 〜 Book(小書 Small · 爆書 Explosive · 轟書 Roaring · 弩書 Ballista) · 〜の童話 = Fairy Tale of 〜 · 魏軍の〜 = 〜 of the Wei Army(이름 병음) ·
  師/讃/仁の遊 = Master/Praise/Benevolence Play · 偉智の遊 = Great Wisdom Play · 遊月・鍵 = `Yuzuki-Key` · トレット = Tret · ムシュフシュ = Mushussu · コードＶＬ = `Code VL `(사람 이름 성 먼저) · ＧＦ = `GF `.
- 키 키워드: 血晶武装［X］する = `Blood Crystal Arm [X] it` · 血晶武装状態 = `Blood Crystal Armed` · 開花する = `blooms` · 【シード】 = 【Seed】 · 【ビート】 = 【Beat】 · 登録者数 = `subscribers`(`you have reached 500,000 subscribers`) ·
  傀儡状態で場に出す = `put it onto your field as a puppet` · ドライブ状態になる = `enters the Drive state` · 改造素材 = Modification Material.
- 2026-12-23 (마지막: 구축덱·디바 나머지·PR·SP) 其ノ無 = `Part None` · 3－遊 = `3-Play` · 【センター】 = `【Center】`(【Assist】와 같게) · 弩中砲/轟中砲 = Ballista/Roaring Center Gun · 轟左砲/轟右砲 = Roaring Left/Right Gun ·
  エナジェ = Energe · エルゼ = Elze · ステコ = Suteko · アイアース = Ajax · サシェ・クロワス = Sashe Croissant · フレン = Fren · 魔使マオ = Matsukai Mao(사람 이름) · 世怜音女学院 = Seraon Girls' Academy(classes.json) ·
  タマ의 달: 満月 Full Moon · 弦月 Quarter Moon · 半月 Half Moon · 三日月 Crescent Moon · 新月 New Moon. シグニゾーンを消す = `erase 1 of your opponent's SIGNI Zones`.
  コラボライバー = Collab Liver(화면 문구와 같게) · 서유기 인물은 병음(Wukong · Sanzang · Bajie · Sha Wujing). 니지산지 EN 라이버는 공식 영문 이름(Pomu Rainpuff 등).
- 2026-12-23 전체 7,137장 번역 끝. strings.json의 _common 선택지 54개도 en.
