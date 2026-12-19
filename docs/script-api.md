# 카드 스크립트 API

카드 스크립트는 `script/c<cid>.lua`(공식, 최상단)나 `expansions/script/c<cid>.lua`(오리카)에 둔다. 유프로식 구조를 따른다.

```lua
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(s.op)
  c:RegisterEffect(e1)
end
function s.op(e,tp) Duel.Draw(tp,1) end
```

- 지속 효과에는 문구 종류를 주석으로 남긴다. `-- [まで]` 대상 고정, `-- [の間]` 동적 대상(【常】·「この間」·「このターン」).
- 짜기 전에 DB의 `texts`(ja)와 그 카드의 FAQ(`cards.json`)를 읽는다.
- 플레이어는 0, 1. `tp`는 그 효과를 쓰는 플레이어.

## 효과 종류(SetType)

| 상수 | 뜻 |
| --- | --- |
| `EFFECT_TYPE_SINGLE` | 그 카드 자신에게 거는 효과(자기 파워 수정, 키워드 등) |
| `EFFECT_TYPE_FIELD` | 범위 안의 카드에 거는 효과(`SetTargetRange`, `SetTarget(function(e,c))`) |
| `EFFECT_TYPE_ACTIVATE` | 아츠·스펠·피스의 사용 효과 |
| `EFFECT_TYPE_IGNITION` | 【起】. `SetTiming(TIMING_*)`, 없으면 메인 페이즈 |
| `EFFECT_TYPE_TRIGGER_F` / `_O` | 【自】·【出】 강제 / 임의. `SINGLE`(자기 이벤트) 또는 `FIELD`(남의 이벤트, `SetRange`)와 더한다 |
| `EFFECT_TYPE_LIFEBURST` | 라이프 버스트 |

## Effect

| 함수 | 설명 |
| --- | --- |
| `Effect.CreateEffect(c)` | 새 효과 |
| `e:SetType(t)` `e:SetCode(code)` `e:SetProperty(p)` | |
| `e:GetAbilityType()` `e:IsAbilityType(mask)` `e:SetAbilityType(k)` | 능력의 분류: `ABILITY_AUTO`(【自】) `ABILITY_ON_PLAY`(【出】) `ABILITY_IGNITION`(【起】) `ABILITY_CONTINUOUS`(【常】) `ABILITY_LIFEBURST` `ABILITY_USE`(아츠·스펠·피스). 타입·코드에서 자동으로 정한다. 「このシグニが…場に出たとき」의 【自】는 `SINGLE` + `EVENT_ON_PLAY`라 【出】으로 보이므로 `e:SetAbilityType(ABILITY_AUTO)`를 붙인다. 능력이 아닌 효과는 0. 카드 텍스트와 맞는지 케이스가 검사한다 |
| `e:SetRange(loc)` | 핸들러가 있어야 하는 위치(`LOCATION_*`) |
| `e:SetTargetRange(self, opp)` | FIELD 효과 범위 |
| `e:SetValue(v)` | 정수, 함수 `(e,c)`. `EFFECT_ADD_CLASS`는 `aux.Class(sys, race)` |
| `e:SetCondition(f)` | 지속: `(e)`, 트리거·【起】: `(e,tp,eg,ep,ev,re,r,rp)` → bool |
| `e:SetDeclare(f)` | `(e,tp,eg,ep,ev,re,r,rp)`. 사용 선언 때(ベット 뒤, 코스트 전, 취소 가능) 모드를 고른다. 고른 모드는 `e:SetLabel`로. 트리거는 대상 바로 앞에 돈다 |
| `e:SetMinCost(f)` | 「使用コストは…減る」 아츠·스펠: `(e,tp,base)` → 가장 많이 줄였을 때의 에나 코스트(쓸 수 있는지 볼 때). 실제 코스트는 `SetDeclare`에서 `Duel.SetUseCost("{R}{C}")` |
| `e:SetTarget(f)` | `(e,tp,eg,ep,ev,re,r,rp,chk)`. `chk==0`이면 쓸 수 있는지만 돌려준다. 그 외에는 대상을 고른다(코스트를 낸 뒤, 취소 불가. 코스트로 트래시에 간 카드도 후보) |
| `e:SetOperation(f)` | 처리 `(e,tp,eg,ep,ev,re,r,rp)` |
| `e:SetEnaCost("{U}{C}")` | 【起】·【出】의 에나 코스트 |
| `e:SetCost(f)` | 에나 외 코스트. `chk==0`이면 낼 수 있는지, 아니면 낸다(버리기 등). 에나 코스트 뒤, 대상보다 먼저 |
| `e:SetCoinCost(n)` | 코인 코스트(プライマル 등) |
| `e:SetExceedCost(n)` | エクシードＮ: 자기 루리그(센터·어시스트) 아래 카드 N장을 루리그 트래시에 |
| `e:SetEncore(n)` | 아츠의 アンコール(코인 n). 내면 사용 뒤 루리그 덱으로 |
| `e:SetEncoreCost("{B}")` | 에나로 내는 アンコール. 카드 코스트와 같이 낸다 |
| `e:SetBet(n)` | 아츠의 ベット(코인 n). 사용할 때 에나 코스트보다 먼저 묻는다. 처리에서 `Duel.IsBet()`로 확인(용어집: ベット) |
| `e:SetBetCost("{G}")` | 「ベットする場合、使用コストは…になる」: ベット하면 사용 코스트가 이것으로. 원래 코스트를 못 내고 이것만 낼 수 있으면 묻지 않고 ベット |
| `e:SetLabelObject(e2)` | `EFFECT_GRANT`가 부여할 능력의 원형(등록하지 않은 효과) |
| `e:SetCountLimit(n, game)` | 《ターン1回》(n=1). `game`이면 《ゲーム1回》. 턴 제한은 장을 떠났다 오면 새 객체라 다시 센다 |
| `e:SetReset(RESET_PHASE+PHASE_END, n)` | 그 페이즈 끝에 사라진다(「ターン終了時まで」) |
| `e:SetReset(RESET_MY_TURN)` | 「次のあなたのターンまで」: 만든 플레이어의 다음 턴이 시작할 때 사라진다 |
| `e:SetLabel(n)` `e:GetLabel()` | 선언 단계에서 고른 모드 등을 대상·처리 단계로 넘길 때 |
| `e:SetDescription(desc)` `e:GetDescription()` | 효과 설명 번호. 트리거·【起】·아츠·스펠마다 `aux.Ability(id,n)`(카드 텍스트의 n번째 능력, 0부터)을 붙인다. 트리거 순서·「발동할까?」·【起】 메뉴·로그에 그 문장이 나온다. 라이프 버스트는 안 붙여도 된다 |
| `e:GetHandler()` `e:GetOwner()` `e:GetOwnerPlayer()` `e:GetHandlerPlayer()` | |

**코스트가 있는 【出】·【自】**: 코스트를 낼 수 있을 때만 「발동할까」를 묻는다. 낼 수 없으면 묻지 않는다(WXDi-D01-015 FAQ 1). 코스트 → 대상 → 처리 순서다.

## Card

| 함수 | 설명 |
| --- | --- |
| `c:RegisterEffect(e)` | 효과 등록. `initial_effect` 안이면 인쇄 능력 |
| `c:GrantEffect(e)` | 능력 부여(「…を得る」) |
| `c:GetCode()` `c:GetOriginalCode()` | 지금 텍스트의 cid / 인쇄 cid |
| `c:GetPower()` `c:GetLevel()` `c:GetColor()` `c:IsColor(col)` | 현재 값(레이어 계산) |
| `c:IsType(t)` `c:IsSigni()` | |
| `c:IsClass(sys, race)` | 0은 「아무거나」: `c:IsClass(0, RACE_YUGU)`(＜遊具＞), `c:IsClass(SYS_SEIZOU, 0)`(＜精像＞), `c:IsClass(SYS_SEIGEN, 0)`(＜精元＞). 둘 다 0은 오류 |
| `c:GetClasses()` | 클래스 코드(系統 << 16 \| 種族) 목록. 좌우가 다 같아야 같은 코드 |
| `c:IsLrigType(t)` `c:GetLrigTypes()` | 루리그 타입: `c:IsLrigType(LRIG_UMR)` |
| `c:GetLocation()` `c:IsLocation(loc)` `c:GetControler()` `c:GetOwner()` | |
| `c:GetPreviousLocation()` `c:IsPreviousLocation(loc)` | 직전에 있던 곳(「デッキから場に出た場合」「場から手札に戻ったとき」) |
| `c:IsFaceup()` `c:IsDown()` `c:IsUp()` `c:IsFrozen()` | |
| `c:HasKeyword(EFFECT_LANCER)` | 키워드 능력이 있는가 |
| `c:GetZone()` | 지금 있는 존 번호(장 위, 아래 카드면 nil) |
| `c:IsInZone("signi_center")` | 그 이름의 존에 있는가(「中央のシグニゾーンにある」) |
| `c:GetFrontCard()` | 정면 존의 시그니(없으면 nil). 존 레지스트리의 정면 링크 |
| `c:IsLifeBurst()` `c:IsCanAttack()` | 【ライフバースト】를 가졌는가 / 어택할 수 있는가 |
| `c:IsRelateToEffect(e)` | 대상으로 고른 객체가 아직 같은 객체인가 |

## Duel

**공용 파일**

| 함수 | 설명 |
| --- | --- |
| `Duel.LoadScript(name)` | `script/<name>`(오리카 팩의 `<팩>_constant.lua` 같은 공용 파일)을 대전마다 한 번 읽는다. 카드 스크립트 맨 위에서 부른다. 없거나 오류면 `false`, 폴더가 든 이름은 거부 |

**조회**

| 함수 | 설명 |
| --- | --- |
| `Duel.GetTurnPlayer()` | |
| `Duel.GetMatchingGroup(f, tp, self_loc, opp_loc, ex, ...)` | 조건에 맞는 카드 묶음 |
| `Duel.IsExistingTarget(f, tp, self_loc, opp_loc, n, ex, ...)` | n장 이상 있는가 |
| `Duel.GetDecktopGroup(p, n)` | 덱 위 n장(맨 위가 첫째) |
| `Duel.GetLifetopGroup(p, n)` | 라이프 클로스 위 n장(맨 위가 첫째) |
| `Duel.IsTeam(p, "アンシエント・サプライズ")` · `c:IsTeam("さんばか")` | 루리그 3체가 모두 그 팀인가 · 그 카드가 그 팀인가(「＜さんばか＞のルリグ」) |
| `Duel.GetDiscardedCount(p)` | 이 턴에 p가 버린 패의 장수(룰·코스트·출현 조건 포함). 「手札を１枚捨てたとき」는 FIELD `EVENT_TO_TRASH` + `r`에 `REASON_DISCARD`(가드로 버린 것은 `REASON_GUARD`도) |
| `Duel.GetUseCost()` `Duel.ReduceCost(cost, "{R}", n)` | 선언 중인 카드의 사용 코스트 / 기호를 n번 뺀 코스트 |
| `Duel.GetArtsUsedCount(p)` `Duel.GetSpellsUsedCount(p)` `Duel.GetRefreshCount(p)` | 이 턴에 p가 쓴 아츠 / 스펠 수 / 리프레시한 횟수 |
| `Duel.GetCoin(p)` | 가진 코인 |
| `Duel.GetDeckMovedCount(p)` | 이 턴에 p의 효과로 상대 카드가 메인 덱으로 옮겨진 장수 |
| `Duel.GetSigniZones(p)` `Duel.HasGate(zone)` | 시그니 존 번호 목록 / 【ゲート】가 있는가 |

**선택**(확정 전 단계에서 부르면 취소할 수 있다)

| 함수 | 설명 |
| --- | --- |
| `Duel.SelectTarget(sel, f, tp, self_loc, opp_loc, min, max, ex, ...)` | 대상 지정. `Duel.GetFirstTarget()` `Duel.GetTargets()`로 꺼낸다 |
| `Duel.SelectCards(sel, g, min, max)` | 대상이 아닌 선택. 고르는 사람이 모르는 카드(상대 패 등)는 뒷면으로 보인다(「見ないで選ぶ」) |
| `Duel.SelectDiscard(p, min, max, f, ...)` | p가 자기 패에서 고른다. 버리기는 `Duel.SendToTrash(g, REASON_DISCARD+…)` |
| `Duel.SelectOption(p, aux.Stringid(id,0), aux.Stringid(id,1), ...)` | 모드 선택. 0부터 번호. 선택지에 str 문장(①②는 DB에 자동으로 들어 있다). 문자열을 넘기면(테스트용) 설명 없이 번호만. `Duel.SelectOption(p, c, ...)`처럼 둘째에 카드를 넘기면 그 카드에 대한 선택으로 요청에 붙는다(「それぞれ手札に加えるかエナゾーンに置き」) |
| `Duel.SelectSecretOption(p, desc1, desc2, ...)` | `SelectOption`과 같지만 고른 것을 상대·관전자에게 알리지 않는다(「対戦相手に見せずに」 WX25-P2-013 FAQ 1, API 3.44) |
| `Duel.SelectYesNo(p)` | |
| `Duel.GetBanisher()` | `EVENT_BANISHED`의 조건·대상·처리에서: 바니시한 시그니(배틀한 시그니, 또는 장의 시그니 능력). 룰·아츠·스펠·라이프 버스트면 nil |
| `Duel.GetCrusher()` | `EVENT_CRUSHED`의 조건·대상·처리에서: 크러시한 시그니·루리그(어택·【ランサー】·장의 카드 능력). 없으면 nil |
| `Duel.IsBet()` | 처리 중인 아츠를 ベット해서 썼는가 |
| `Duel.CanPayEna(p, "{W}")` `Duel.SelectEnaCost(p, "{W}")` | 처리 중의 「《白》を支払ってもよい」: 낼 수 있는지 보고 `SelectYesNo` 뒤 고른 에나를 `Duel.SendToTrash(g, REASON_COST)` |
| `Duel.SelectZone(p, {zone, ...})` | 존 고르기. 후보가 없으면 nil. 고른 존은 그 능력이 뒤에 등록하는 FIELD 효과에 존 꼬리표로 붙어 화면에 「지정」으로 보인다(3.46, 스크립트는 따로 할 일 없음) |
| `Duel.AnnounceNumber(p, lo, hi)` | 숫자 선언 |
| `Duel.SelectOrder(p, g)` | p가 순서를 정한 묶음(「置く順番は対戦相手が選ぶ」 → `SendToDeckBottom(…, false)`) |
| `Duel.RevealCards(g)` | 공개. 양쪽이 본다. 패의 카드면 `EVENT_REVEALED_FROM_HAND` |
| `Duel.ConfirmCards(p, g)` | p가 본다(「見る」) |
| `Duel.SetSelectCheck(f)` | 바로 다음 선택(`SelectTarget`·`SelectCards`·`SelectDiscard`)에 추가 검증 `f(g) → bool`을 건다. 맞지 않는 조합은 거부되고 다시 고른다. 후보가 없어 그 선택을 건너뛰어도 버려진다. 예: `Duel.SetSelectCheck(aux.DistinctClasses)` |

**처리**

| 함수 | 설명 |
| --- | --- |
| `Duel.Draw(p, n)` | 뽑는다 |
| `Duel.EnaCharge(p, n)` | 【エナチャージＮ】. 에나에 놓인 카드 묶음을 돌려준다. 도중에 덱이 없어지면 거기서 끝 |
| `Duel.Banish(c 또는 g)` | 바니시. 시그니 존에 있는 것만, 바니시한 장수를 돌려준다 |
| `Duel.SendToTrash(c 또는 g, reason)` `Duel.SendToHand(…)` `Duel.SendToEna(…)` | 주인의 그 존으로 |
| `Duel.SendToDeckBottom(g, shuffle)` | 덱 맨 아래. `shuffle`이면 섞어서 |
| `Duel.SendToLife(c 또는 g, reason)` | 주인의 라이프 클로스 맨 위에. 밖에서 왔으면 카드마다 `EVENT_LIFE_ADDED`(라이프 안 순서 바꾸기는 아니다) |
| `Duel.Crush(p, n, refill)` | 효과로 라이프 클로스 n장 크러시(버스트는 룰 처리에서). 크러시한 묶음. `refill`이면 그 카드가 에나로 갈 때 대신 트래시 + 덱 위 1장을 라이프에(WD06-009) |
| `Duel.SendToDeckPosition(c, n)` | 덱 위에서 n번째(1 = 맨 위). 덱이 n-1장보다 적으면 맨 아래 |
| `Duel.SendToDeckShuffle(g, p)` | 「デッキに加えてシャッフルする」. 옮긴 카드가 없어도 p의 덱을 섞는다 |
| `Duel.MoveSigni(c, zone)` | 같은 주인의 빈 시그니 존으로(같은 객체). 치어 존의 시그니도 시그니 존으로 옮길 수 있다 |
| `Duel.ChangeControl(c, zone)` | 컨트롤 변경(오리카용): 상대의 빈 시그니 존으로(같은 객체). 컨트롤러는 존의 주인, 장을 떠나면 주인의 존으로 |
| `Duel.AddPlayerCounter(p, kind, n)` `Duel.GetPlayerCounter(p, kind)` | 오리카용 플레이어 카운터. kind는 팩이 정하는 번호(`<팩>_constant.lua`), 0 아래로 내려가지 않는다. 아직 화면에 안 보인다 |
| `e:SetFlipTo(cid)` | 레조나 출현 조건(`EFFECT_RESONA`): 이 조건으로 내면 다른 면 cid로 장에 나온다(양면 레조나의 B면 조건을 A면에) |
| `Duel.CenterGrewThisTurn(p)` | 이 턴에 p의 센터 루리그가 그로우했는가(그로우 페이즈·효과 모두. 「このターンにセンタールリグをグロウしていない場合」) |
| `Duel.BecomeCopy(c, cid, reset)` | 「…と同じカードになる」·「《サーバント　ＺＥＲＯ》にする」: c가 cid의 카드가 된다(이름·색·레벨·파워·클래스·인쇄된 능력). 걸려 있던 수정·얻은 능력은 이어받지 않는다. 원래 정보는 `c:GetOriginalCode()`. `aux.SERVANT_ZERO` = 5409 |
| `EVENT_UP` · `EVENT_POWER_DOWN` · `EVENT_POWER_ZERO` · `EVENT_TRAP_SET` · `EVENT_ON_PLAY_FIRED` · `EVENT_LIFE_LEFT` | 업 상태가 됐다(업 페이즈·효과) · 효과로 파워가 줄었다(ev = 줄어든 값, rp = 효과의 플레이어) · 파워가 0 이하가 됐다(룰 바니시 전) · 【トラップ】 설치 · 【出】 능력 발동 · 라이프 클로스가 다른 영역으로. ep = 그 카드의 컨트롤러(주인). `c:IsUpByEffectThisTurn()` |
| `RESET_ATTACK` · `RESET_PHASE + PHASE_*` | 「そのアタックの間」(그 어택이 끝나면) · 그 페이즈가 끝나면(엔드 페이즈뿐 아니라 모든 페이즈). 「次のあなたのターン終了時まで」는 `RESET_PHASE+PHASE_END`에 횟수(내 턴이면 3, 상대 턴이면 2) |
| `EFFECT_SKIP_PHASE`(`PHASE_MAIN`) · `EFFECT_SKIP_PHASE`(`PHASE_ATTACK`) · `EFFECT_DRAW_LIMIT` · `EVENT_LRIG_ATTACK_STEP` | 메인 페이즈 스킵 · 어택 페이즈 스킵 · 「カードを合計Ｎ枚までしか引けない」(그 턴 합계) · 「ルリグアタックステップ開始時」 |
| `Duel.AddAttackPhase()` · `Duel.IsExtraAttackPhase()` · `Duel.EndAttackPhase()` | 「追加のアタックフェイズを加える」(이 턴의 어택 페이즈 뒤에) · 지금 그 추가 어택 페이즈인가 · 「このアタックフェイズを終了する」 |
| `Duel.Rearrange(chooser, p, trap)` | 「すべてのシグニ / 【トラップ】を好きなように配置し直す」: chooser가 「카드 하나 → 옮길 존」을 그만둘 때까지 고른다(같은 객체, 시그니는 EVENT_SIGNI_MOVED) |
| `EFFECT_BANISH_REPLACE` · `Duel.ReplaceBanish(c)` | 「（この）シグニがバニッシュされる場合、代わりに…」: 바니시될 카드에(SINGLE 또는 FIELD+대상). SetValue(e, c) = 대신할 수 있는가, SetOperation(e, tp, eg) = 대신하는 행동(eg = 그 카드). 「～てもよい」면 컨트롤러에게 묻고 `EFFECT_FLAG_REPLACE_FORCED`면 반드시. 【チャーム】과 함께 하나를 고른다. 효과·배틀·룰 처리의 바니시 모두(대신하면 【ランサー】 없음). 같은 능력으로 한 바니시를 두 번 대신하지 않는다(WX12-024 FAQ 6). `Duel.Banish`가 부른다 |
| `EFFECT_MOVE_REDIRECT` · `aux.REDIRECT.*` · `aux.GrantRedirect(e, tc, fn, reset)` | 「…に置かれる / 場を離れる場合、代わりに…に置かれる」: 카드에(SINGLE, 또는 FIELD를 위치 범위·`SetTarget`으로) 또는 옮겨질 카드의 컨트롤러에(FIELD `(1,0)`·`(0,1)`). SetValue(e, c, from_loc, to_loc, reason, rp) → 새 LOCATION_*(그대로면 nil), 둘째 값 true면 덱 맨 아래. 카드에 걸린 것 → 플레이어에 건 것 순서로 맞는 것을 하나 적용하고, 남은 것은 바뀐 곳에 대해 다시 본다(같은 효과는 한 번). 바니시할 때 맞는 것이 둘 이상이면 바니시되는 카드의 컨트롤러가 먼저 적용할 것을 고른다(WXDi-P13-045 FAQ 2, 선택지 이름은 그 효과의 `SetDescription`). 바니시면 reason에 `REASON_BANISH`가 있고 `Duel.GetBanisher()`가 바니시한 카드. 미리 만든 값: `aux.REDIRECT.BANISH_TO_TRASH`(바니시 → 트래시) · `ZERO_TO_TRASH`(파워 0 이하 룰 바니시) · `KILL_TO_TRASH`(이 카드가 바니시한 것, FIELD `(0,LOCATION_SZONE)`) · `LEAVE_TO_LTRASH` · `LEAVE_EXCLUDE`(장을 떠나면) · `RESONA_TO_LTRASH` · `CHECK_TO_TRASH` |
| `Duel.LoseAbility(e, reset)` | 「（ターン終了時まで、）この能力を失う」: 능력 e를 reset(기본 턴 종료 시)까지 잃는다 |
| `EFFECT_FLAG_COIN_TECH` · `Duel.NegateCoinTechs(turn, reset)` | コイン技(「オーネスト」처럼 코인을 내는 이름 붙은 능력, WX16-002 FAQ 3)에 SetProperty · 「…前のターンに発動したコイン技を無効にする」: turn에 처리된 コイン技가 만든 효과·얻게 한 능력을 reset(기본 턴 종료 시)까지 멈춘다. 양쪽 플레이어 것, 이미 일어난 일은 그대로(FAQ 4). 효과는 등록될 때 처리 중이던 능력을 기억한다(`made_by`) |
| `EFFECT_ADD_TIMING` · `EFFECT_RIDE_TIMING` | 「（追加で）《アタックフェイズアイコン》を持つ / 得る」: 아츠·키·레조나(출현 조건)에 value = TIMING_* 비트(`c:HasTiming`도 본다). 키는 메인 페이즈 밖에서도 낼 수 있다 · 「【ライド】を…持つかのように使用できる」(플레이어에) |
| `e:SetBet(n, max)` · `Duel.GetBetCount()` | ベット 코인을 n~max 중에서 고른다(「好きな枚数」「《コイン》or《コイン》《コイン》」) · 처리 중인 아츠에 ベット한 코인 수 |
| `aux.HolographTop(tp)` · `EFFECT_HOLOGRAPH_PEEK` | ホログラフの効果で「デッキの一番上を公開する」 카드(공개는 부르는 쪽). EFFECT_HOLOGRAPH_PEEK면 먼저 3장을 보고 순서를 바꾼다(WX16-004) |
| `Duel.UseFree(c, p, pay, mult)` | `pay`가 없으면 왼쪽 위 코스트만 없고 늘어난 코스트는 낸다(낼 수 없으면 쓰지 못한다, WXEX2-14 FAQ 4). `mult` = 왼쪽 위 코스트 배수(「２倍支払って」) |
| `Duel.UseExceedFree(p, lrig, n)` | 「エクシードの値がｎ以下の能力１つをコストを支払わずに使用する」(lrig가 nil이면 내 루리그 모두). 《ターン１回》는 지키고 늘어난 코스트는 낸다 |
| `EVENT_ATTACK_END` · `EVENT_DECK_TO_TRASH` | 「そのアタック終了時」(배틀·데미지와 그 뒤 처리까지 끝난 뒤, eg = 어택한 카드) · 「効果１つによってデッキから…トラッシュに置かれたとき」(효과 하나가 끝날 때 그 효과로 덱에서 트래시에 간 카드를 모아 한 번) |
| `c:IsPreviousCross()` · `c:GetPreviousControler()` | 장을 떠날 때 크로스 상태였는가 · 직전에 있던 존의 주인(붙어 있던 카드는 붙은 시그니 쪽) |
| `Duel.GetFieldTrashedCount(p)` | 이 페이즈에 장에서 트래시에 놓인 p의 시그니 수 |
| `EFFECT_FLAG_RESONA_LTRASH` · `EFFECT_FLAG_RULE_TRASH` · `EFFECT_FLAG_LOSE_TIMED` | 출현 조건의 레조나는 루리그 트래시에 · `EFFECT_CANNOT_PLAY`를 장의 시그니에도 걸어 룰 처리로 트래시 · `EFFECT_LOSE_KEYWORD`를 나온 순서로(그 카드 자신의 것은 늘 잃는다) |
| `EFFECT_GUARD_COST`(`GUARD_COST_ENA`) | 「対戦相手は追加で《無》《無》を支払わないかぎり【ガード】ができない」(FIELD `(0,1)`, value = 추가 《無》 개수, 겹치면 더한다) |
| `EFFECT_GUARD_COST`(`GUARD_COST_TAX`) | 「追加で手札を１枚捨てるか《無》を支払わないかぎり【ガード】ができない」(FIELD, 그 플레이어에. 가드 한 번마다 value번 패 1장 또는 《無》. WXDi-P05-005) |
| `EFFECT_GUARD_COST`(`GUARD_COST_BY_THREE`, 값 1) | 「《ガードアイコン》を持つカードを１枚捨てる代わりに手札を３枚捨ててもよい」(FIELD, 그 플레이어에. WXDi-P06-006) |
| `EFFECT_COST_RECOLOR` | 「使用コストに含まれるエナコスト１つを選んで代わりに《無》として支払ってもよい」(FIELD, SetTarget = 그 카드, `EFFECT_FLAG_NEXT_USE`면 한 번 쓰고 사라짐. WXDi-P06-066) |
| `EFFECT_ATTACK_DECLARE` | 「このシグニがアタックする場合、代わりに…してアタックし」(SINGLE, SetOperation이 어택 선언 때 「アタックしたとき」보다 먼저 돈다. WXDi-P05-069) |
| `EVENT_ENA_LEFT` | 「エナゾーンからカード１枚が他の領域に移動したとき」(카드마다. ep = 주인, r = 이유. WXDi-P06-038) |
| `TIMING_PIECE_CUTIN` | 상대가 피스를 쓸 때 컷인(`EFFECT_ADD_TIMING`으로 준다). 【チーム】 피스는 `aux.TEAM_PIECES[cid]` (WXDi-P05-006) |
| `Duel.SetBurstCost(c, cost, 상대)` | 크러시된 c의 라이프 버스트를 상대가 쓰겠다고 고르면 이 효과의 플레이어가 cost를 내고 발동하지 않게 할 수 있다(WXDi-P06-001) |
| `Duel.PayCoin(p, n)` | 처리 중의 「《コインアイコン》を支払ってもよい」: 코인이 n장 이상이면 내고 true(모자라면 내지 않고 false) |
| `Duel.HasGainedCoin(p)` · `EFFECT_NO_COIN_GAIN` | 이 게임에 《コインアイコン》을 얻은 적이 있는가(상한으로 늘지 않은 것은 아니다) · 「あなたは《コインアイコン》を得られない」(플레이어에. WXDi-P07-006) |
| `aux.HARMONY[cid]` | 【ハーモニー】를 가진 카드(`aux.AddHarmony`가 표시. 「【　　】アイコンを持たない」) |
| `EFFECT_ABILITY_VETO` | 「対戦相手のシグニの【自】【出】【起】能力が発動する場合、…てもよい。そうした場合、代わりに発動したその能力は何もしない」(장의 시그니에 SINGLE, `SetCost` = 대신 하는 것(chk==0이면 할 수 있는가). 상대가 그 능력의 코스트를 낸 뒤 묻는다. WXDi-P08-044). `SetLabel(1)` + `SetEnaCost`면 반대로 「対戦相手が…を支払わないかぎり、その（【自】）能力は何もしない」(그 능력의 플레이어가 묻고 낸다, 루리그에 걸어도 된다, SPDi43-01) |
| `Duel.PutLrigFaceDown(c 또는 g)` · `LOCATION_LRIG_FACEDOWN` · `LOCATION_LRIGZONE` | 「ルリグゾーンに裏向きで置く」: 주인의 루리그 존 뒷면 칸에(주인만 본다). 그 카드가 쓰는 【起】는 `SetRange(LOCATION_LRIG_FACEDOWN)`으로 그 카드에 준다(WXDi-P09-066) · 루리그 존 전체(센터·어시스트·키·뒷면 카드) |
| `EFFECT_PAY_AS_ENA` | 「…をエナゾーンにあるかのように（トラッシュに置いて）支払える」: FIELD로 `SetTargetRange`(그 카드가 있는 위치)·`SetTarget`(어느 카드)·`SetCondition`(기간). value = 이 효과로 한 턴에 낼 수 있는 장수(0 = 제한 없음, 효과·그 카드 객체마다 따로 센다). 낸 카드는 트래시로, 인쇄된 【マルチエナ】도 에나에 있는 것처럼 본다. 쓸 수 있는지 볼 때는 장수 제한을 세지 않고 낼 때 거부한다. 예: 「このシグニの下にあるカード…１ターンに３つまで」 = `SetTargetRange(LOCATION_UNDER,0)` + `x:GetHost()==e:GetHandler()` + value 3(WXDi-P10-041) |
| `Duel.GetCrushedCount(p, true)` · `Duel.GetPiecesUsedCount(p)` | 직전 턴에 크러시된 p의 라이프 클로스 수(「直前のターンに…クラッシュされていた」 WXDi-P11-001) · 이 턴에 p가 쓴 피스 수(WXDi-P11-046) |
| `EVENT_PUT_UNDER` · `Duel.GetReasonCard()` | 효과로 장의 카드 아래에 놓였다(`Duel.PutUnder`, eg = 그 카드. 「このカードがシグニの下に置かれたとき」는 SINGLE + `SetRange(LOCATION_UNDER)`, WXDi-P11-063) · 지금 처리 중인 효과를 낸 카드(「…の効果によってしか新たに場に出せない」는 `EFFECT_CANNOT_PLAY`의 조건에서 본다, WXDi-P11-050) |
| `e:SetOwnerPlayer(p)` | 효과를 가진 플레이어를 바꾼다. 「このゲームの間、対戦相手は以下の能力を得る」는 상대에 `RegisterEffect`하기 전에(그 능력의 플레이어·고르는 사람이 상대, WXDi-P11-002) |
| `EFFECT_ZONE_LOCK` + `SetEnaCost` · `EFFECT_ATTACK_COUNT`(플레이어에) `SetLabel(1)` | 「…を支払わないかぎり指定されたシグニゾーンにシグニを新たに配置できない」: 낼 수 있으면 놓을 때 낸다(메인 페이즈·효과 모두, WXDi-P11-009 FAQ 2) · 「シグニアタックステップにシグニで合計一度しか」를 턴 전체로(추가 어택 페이즈 포함, WXDi-P11-TK02 FAQ 2) |
| `aux.AllDissona(tp)` · `aux.IsDissona(c)` | 「あなたの場にあるすべてのシグニが《ディソナアイコン》」(1체 이상, 모두) · 《ディソナアイコン》 필터 |
| `SET_DISSONA` · `Duel.GainBarrier(p, kind, n)` · `Duel.GetBarrier(p, kind)` | 《ディソナアイコン》(`c:IsSetCard(SET_DISSONA)`. 이름에 「//ディソナ」가 든 시그니 + `tools/setcodes.json` cids의 스펠·피스) · 「【シグニバリア】(kind 0)·【ルリグバリア】(kind 1)をＮつ得る」: 그 종류(시그니·루리그)에게서 데미지를 받을 때 강제로 1개 소비(효과 데미지도, 크러시는 아니다. 다른 「受けない」 효과가 먼저, WXDi-P12-001 FAQ) |
| `Duel.SetBurstCost(c, cost, 주인)` · `Duel.GetUsedCards(p)` · `EFFECT_DOUBLE_BURST` + `EFFECT_FLAG_NEXT_USE` | 「対戦相手が《無》を支払わないかぎり、そのカードのライフバーストは発動しない」: 크러시된 c의 라이프 버스트가 발동할 때 주인이 내야 한다(WXDi-P12-047) · 이 턴에 p가 쓴 아츠·스펠·피스 묶음(WXDi-P12-075) · 「このターン、次に…ライフバーストが発動する場合、代わりに二度」: 한 번 쓰면 사라진다(WXDi-P12-035) |
| `Duel.GetCoinsPaid(p)` · `Duel.GetRevivedCount(p)` | 이 턴에 p가 낸 《コインアイコン》 수(ベット·コイン技·코인 코스트 모두. WXDi-P09-039) · 이 턴에 트래시에서 p의 시그니 존에 나온 시그니 수(WXDi-P09-045) |
| `EFFECT_REDUCE_COST` + `EFFECT_FLAG_NEXT_USE`를 루리그에 | 「次にルリグをグロウする場合…減る」: 다음 그로우(어시스트 포함) 한 번에 쓰이고 사라진다. 줄일 기호가 없어도 쓴다(WXDi-P09-001 FAQ 2) |
| `EFFECT_DAMAGE_SUBSTITUTE`를 장의 시그니에 | 「…アタックによってダメージを受ける場合、代わりにこのシグニを場からトラッシュに置いてもよい」(FIELD `(1,0)`, 값 1이면 어택 데미지만. WXDi-P08-054) |
| `EFFECT_INVERT_POWER`(`POWER_INVERT_MINUS`, 카드에) · `EFFECT_NO_REFRESH_LIFE` · `EFFECT_NO_DAMAGE` + `aux.DAMAGE.SIGNI` + `EFFECT_FLAG_NEXT_USE` | 「このシグニのパワーが対戦相手の効果によって－される場合、代わりに＋」(SINGLE) · 「ライフクロスはリフレッシュによってトラッシュに移動しない」(FIELD를 플레이어에) · 「次にシグニからダメージを受ける場合」(시그니에게서만) |
| `EFFECT_LEAVE_GUARD`를 SINGLE로 | 자기 자신의 「場を離れる場合、代わりに…」(상대 효과로 옮겨질 때. 대신하는 행동은 `aux.LEAVE_GUARD_OPS[cid]`, WXDi-P00-038) |
| `c:GetOriginalPower()` | 카드에 표기된 파워(「表記されているパワーと異なるパワー」) |
| `c:GetOriginalLevel()` | 카드에 표기된 레벨(「基本レベルは…になる」의 대상을 고를 때) |
| `aux.DistinctClasses(g, n)` | n을 주면 「g에서 서로 다른 클래스를 가진 n장을 고를 수 있는가」(트래시·에나에서 고를 때) |
| `EFFECT_NO_UP` value 1 · `EFFECT_NO_DAMAGE` + `aux.DAMAGE.LRIG` · `EFFECT_NO_OPP_POWER`(카드에) value +4 | 「アップフェイズにアップしない」(효과로는 업한다) · 루리그의 효과 데미지도 막는다 · 컨트롤러 자신의 효과로 바뀌는 것을 막는다 |
| `EFFECT_ATTACK_DOWN` · `EFFECT_ATTACK_COUNT` · `EFFECT_POWER_CAP` | 「ダウン状態でもアタックできる」 · 카드에 걸면 이 턴에 그 카드가 어택할 수 있는 횟수(정수·함수, 「一度しか」 = 1), 플레이어에 걸면 시그니 어택 스텝마다 시그니 전체 횟수(`SetLabel(1)`이면 턴 전체) · 「パワーはＮより大きくならない」(마지막에 자른다) |
| `EFFECT_ON_PLAY_COST_DOWN` · `EFFECT_ATTACK_BOTH_SIDES` · `EFFECT_EMPTY_ZONE_DAMAGE` | 「次に【出】能力を発動する場合…減る」(플레이어에, ena_cost. 다음 【出】을 발동하면 사라진다) · 「正面に加えてその両隣にもアタック」 · 「シグニのないシグニゾーンにアタックする場合…ダメージを与える」(플레이어에, target = 시그니) |
| `Duel.CanGrow(c, p)` | 센터 루리그를 루리그 덱의 c로 통상대로 그로우할 수 있는가(레벨·루리그 타입·코스트·【グロウ】). `Duel.Grow`의 후보는 레벨을 직접 비교하지 말고 이걸로 거른다(API 3.43) |
| `Duel.PutOnField(c, p, no_play, down, no_rise)` · `Duel.Grow(c, p, no_play)` | 5번째: 「【ライズ】を無視して」(빈 존에만) · 3번째: 그로우한 루리그의 【出】은 발동하지 않는다 |
| `Duel.GetEnaPlacedThisTurn(p, by_cost_effect, from)` · `c:GetFieldID()` | 이 턴에 p의 에나 존에 놓인 카드(지금 어디 있든). `from`(LOCATION_*)을 주면 놓이기 전 위치가 그것인 것만(놓일 때 기록. 「デッキから…エナゾーンに移動していた」 WXDi-P02-074) · 지금 객체 번호(영역을 옮기면 바뀐다) |
| `Duel.LoseGranted(c)` · `EFFECT_LOSE_GAINED` | 「効果によって得ている能力を失う」: 준 능력을 없애고, 다른 카드의 【常】·조건 붙은 「…を得る」로 가진 키워드도 이 턴 동안 잃는다(뒤에 얻는 것은 가진다) |
| `Duel.AttachFaceDown(c, host)` · `EFFECT_ATTACH_RETURN` · `EVENT_ATTACH_RETURNED` | 뒷면으로 붙인다 · 붙은 시그니가 떠나는 경우 추가로 공개해 패에 · 그때의 이벤트(「この方法で…公開したとき」) |
| `EFFECT_SEARCH_REVEAL` · `c:GetSearchRevealCost()` | 「デッキからカードを探している間、このカードを公開し…を支払ってもよい。そうした場合、これを手札に加える」(덱에서 SINGLE, ena_cost. `aux.Search`가 끼워 넣는다) |
| `EFFECT_GROW_ANY_TYPE` · `EFFECT_IGNORE_LIMIT_CARD` | 「このルリグにグロウするためのルリグタイプは無視される」(루리그 덱의 그 루리그에) · 「…の限定条件を無視して場に出すことができる」(플레이어에, target = 그 시그니. 장에 있는 동안도) |
| `e:SetEncoreCost(f)` | アンコール 코스트가 에나가 아닐 때 `function(e,tp,...,chk)`(「アンコール －手札から…を１枚捨てる」). 카드 코스트와 같이 낸다 |
| `EFFECT_FLAG_CROSS_ALL`(0x20000) | EFFECT_CROSS: 「《A》の右　かつ　《B》の左」 표시된 조건을 모두 채워야 한다(`aux.AddCross(...):SetProperty`) |
| `EFFECT_SET_CLASS` · `EFFECT_ALL_CLASS` | 「クラスを失い、＜…＞を得る」(value = 클래스 하나. ADD_CLASS와 타임스탬프 순) · 「すべてのクラスを持つ」(IsClass가 늘 참) |
| `EFFECT_ATTACK_COST` | 「…を支払わないかぎりアタックできない」·「手札をＮ枚捨てないかぎり」: 시그니에(SetEnaCost = 에나, value = 버릴 장수). 낼 수 없으면 어택 후보가 아니고, 어택하면 선언할 때 낸다 |
| `EFFECT_NO_ATTACK_DAMAGE` · `Duel.GetAttacker()` | 「それはこのアタックでダメージを与えない」(어택하는 카드에 SINGLE, RESET_ATTACK. 【ランサー】 크러시는 대미지가 아니라 그대로) · 지금 어택하고 있는 카드 |
| `EFFECT_ACCE_LIMIT` · `c:CanAcce()` · `c:GetAcceCount()` · `c:GetAcceGroup()` | 붙일 수 있는 【アクセ】 장수(value 0 = 제한 없음, 기본 1). 넘치면 룰 처리 8로 트래시(WX16-031 FAQ 2) · 하나 더 붙일 수 있나 · 장수 · 그룹. 「アクセされていない」 대신 CanAcce |
| `EFFECT_ACCE_COST_DOWN` · `aux.AddAcce` | 「このシグニにアクセするための…コストは《緑×1》減る」. AddAcce는 붙일 시그니를 선언 때 고르고 그에 따라 코스트를 정한다 |
| `EFFECT_ANY_LEVEL`의 value · `c:CanBeLevel(lv)` · `c:GetAnyLevels()` · `aux.AnyLevels(c)` | 다룰 수 있는 레벨 비트(1<<레벨, 0이면 1~4). 「レベル４として」 = `1<<4`, 「１～３」 = `0xE` · 레벨 lv로 다룰 수 있는가 · 비트(실제 레벨 포함) · 목록. 고를 때는 `aux.RefLevel` |
| `aux.IsLevelSigni(c, lv)` | 「レベルＮのシグニ」인가: 시그니면 `CanBeLevel(lv)`, 《ムーン・バイツ》처럼 `EFFECT_ANY_LEVEL`을 가진 스펠도(덱·트래시에서 주인의 효과가 볼 때). 장에 내는 효과는 `IsSigni()`로 고른다 |
| `Duel.FireTrapIcon(c)` | 체크 존의 카드도 된다(「チェックゾーンに置き…《トラップアイコン》を発動させる」). 끝난 뒤 체크 존에 남아 있으면 트래시로 |
| `Duel.FireTrapOf(c, src)` · `c:HasTrapIcon(printed_only)` | 「それのトラップ能力を得て、その能力を発動する」: 바로 처리한다 · 얻은 《トラップアイコン》도 본다(printed_only면 인쇄된 것만) |
| `Duel.PayEna(p, cost)` | 효과 처리 중에 에나 코스트를 낸다(「《無》を支払ってもよい。そうした場合」). 낼 수 없으면 false |
| `EFFECT_MOVE_REDIRECT` + `aux.REDIRECT.CHECK_TO_TRASH` · `EFFECT_NO_BURST`(플레이어에) + `EFFECT_FLAG_NEXT_USE` | 「チェックゾーンを離れる場合、代わりにトラッシュ」(카드에) · 「次にクラッシュされる…一番上のカードのライフバーストは発動しない」(플레이어에, 한 번) |
| `LOCATION_UNDER` · `c:GetHost()` | 다른 카드의 아래에 있다. 「このカードの上にある…」는 SetRange(LOCATION_UNDER)로 걸고 target에서 `x==e:GetHandler():GetHost()` |
| `Duel.SelectTargetGroup(p, g, min, max)` | 그룹에서 대상을 고른다(아래 카드처럼 위치로 모을 수 없는 카드). 그 밖은 SelectTarget과 같다 |
| `c:WasUnder(h)` | h가 마지막으로 장을 떠날 때 c가 그 아래에 있었다(「このシグニの下にあった」) |
| `EFFECT_PAY_MULTI` | 한 장으로 여러 기호를 낸다. value = 색 \| 최소<<8 \| 최대<<12 \| 《無》 가능<<16. 에나 존 카드에 FIELD로(「《緑》《緑》を支払う際、代わりに…」), 에나 존 밖의 카드에 SINGLE로 걸면 그 카드가 지불 수단(키는 루리그 트래시로) |
| `EFFECT_ADD_PAY_COLOR`(FIELD `(LOCATION_ENA,0)`) | 「《赤》か《青》を支払う際、代わりに《白》」: 플레이어에. value = 그 색 \| 더 낼 수 있는 색<<8 |
| `e:SetPayLimit(f)` · `EFFECT_FLAG_PAY_COLORED` · `EFFECT_PAY_COLORED_ONLY` | 「《無》コストは…でしか支払えない」(f(e, c) → 색 비트) · 「この能力の使用コストは無色ではないカードでしか」(효과 속성) · 「無色のカードでエナコストを支払えず」(플레이어에) |
| `EFFECT_COIN_COST_ZERO` · `aux.CenterColor(p)` | 키를 낼 코인 코스트 0(루리그 덱에서 SINGLE) · 센터 루리그의 색 |
| `EFFECT_FLAG_EICHI` · `aux.EichiCon(n)` · `aux.eichi_level[cid]` | 【英知】 능력 표시. `SetCondition(aux.EichiCon(n))`이면 저절로 붙는다(함수로 감싸면 `SetProperty`를 직접). 【英知】 조건이 레벨을 다르게 볼 때는 `aux.eichi_level[cid] = function(x, atk) return lo, hi end` |
| `EFFECT_FLAG_LAYER` · `aux.LayerProp(n)` · `aux.HasLayer(c)` · `aux.SelectLayer(tp, src)` · `Duel.GainLayer(c, src, n, reset)` · `c:GetLayerIndices()` | 【レイヤー】로 주는 효과에 `SetProperty(aux.LayerProp(n))`(n = 카드 안의 번호). 「【レイヤー】を持つ」는 이 표시로 본다. 「それの《レイヤーアイコン》能力１つを得る」: SelectLayer로 번호를 고르고 GainLayer(n = 0이면 전부). 둘 이상이면 strings.json에 선택지 문자열 |
| `EVENT_ABILITY_FIRED` · `e:IsHasProperty(prop)` · `c:GetTriggerDescs(prop, kind)` | 트리거 능력이 발동했다(eg = 그 카드, ep = 그 능력의 플레이어, re = 그 능력). 「【自】の【英知】能力が発動したとき」 = `re:IsHasProperty(EFFECT_FLAG_EICHI) and re:IsAbilityType(ABILITY_AUTO)` |
| `EFFECT_NO_BURST`(크러시하는 카드에) | 「このシグニによってクラッシュされたカードのライフバーストは発動しない」(가진 시그니가 크러시한 카드) |
| `EFFECT_NO_OPP_POWER` / `_CARD`의 value | 막는 플레이어가 만든 수정은 그 시그니 자신에게 인쇄된 것(「このシグニのパワーは＋…」)도 막는다(사용자 결정 2026-12-14). 0 = 증감 모두, 1 = 감소만(「減少しない」), 2 = 증가만(「＋されない」), 3 = 【常】 능력(얻은 것·【チーム常】 포함)의 증가만(「対戦相手の【常】能力の効果によって…＋されない」 WXDi-P14-048. 효과가 만든 ＋는 그대로) |
| `EFFECT_GAIN_ABILITIES`의 property | 얻는 쪽에 `EFFECT_FLAG_EICHI`·`LAYER`를 주면 아래 카드의 그 속성 능력만 얻는다(「…の【常】の【英知】能力を得る」) |
| `EFFECT_NO_MOVE` · `aux.GrantNoMove(e, tc, kind, reset)` · `c:HasNoMove(kind)` · `aux.NoMoveByOpp(c, desc, range, to, filter, cond, extra)` | 「…に移動しない」「バニッシュされない」「手札に戻らない」: 카드에(SINGLE·FIELD). 모든 이동(효과·배틀·룰·코스트)에 묻는다. value = 함수 (e, c, to_loc, reason, rp) → true면 막는다(바니시면 reason에 `REASON_BANISH`. 효과 이동만 막으려면 `reason&REASON_EFFECT`를 본다) 또는 정수 `NOMOVE_BANISH`(「バニッシュされない」: 효과·배틀·파워 0 이하 룰) · `NOMOVE_BOUNCE`(장에서 패로) · `NOMOVE_SELF_TRASH`(자기 효과·코스트로 장에서 트래시, 리무브·출현 조건 포함. 룰 처리는 된다)(합칠 수 있다). 값이 없으면 효과 이동 전부. `EFFECT_FLAG_NEXT_USE`면 한 번 막고 사라진다(「次にバニッシュされる場合」) · `c:HasNoMove(kind)` = 그 정수 값이 걸려 있는가 · 「対戦相手の効果によって」 헬퍼(to = 막을 목적지, 0이면 전부). `aux.LOCATION_NONFIELD` = 「場以外の領域」 |
| `EFFECT_NO_UP` · `EFFECT_NO_ENCORE_BET` · `EFFECT_NO_PUT_NONHAND` · `EFFECT_GROW_ONLY` · `EFFECT_CRUSH_LIMIT` | 「アップしない」(`SetOperation`이 있으면 업 페이즈에 업하기 직전에 그 처리를 한다: 「…ないかぎりアップしない」, 피했으면 `e:SetLabel(1)`로 그 효과가 지워진다. WXDi-P13-075) · 「アンコールとベットをできない」 · 「自身の効果によって手札以外からシグニを場に出せない」 · 「…にしかグロウできない」(target = 다음 루리그) · 「ライフクロスは１ターンにＮ枚までしかクラッシュされない」 |
| `Duel.Flip(c, cid)` | 「このルリグを裏返す」: 양면 카드 c가 다른 면 cid가 된다(같은 핸들·자리·밑의 카드). 이 카드에 걸린 효과는 인쇄된 능력까지 모두 사라지고 그 면의 능력을 새로 얻는다(rule_240419). `EVENT_FLIPPED`(ev = 전의 cid). 됐으면 true |
| `Duel.Cheer(c)` · `aux.AddCheer(c, desc, cost)` | 「このシグニをチアガールにする」: 시그니 존 → 빈 치어 존(같은 객체). 옮겼으면 true · 「【出】(cost)：このシグニをチアガールにする。」 |
| `Duel.GetAttackZone()` | 지금 어택이 정면 대신 어택한 존(치어 존의 시그니, `EFFECT_ATTACK_ZONE`). 없으면 nil(「正面以外のシグニゾーンにアタックしたとき」) |
| `Duel.FireTrapIcon(c)` | 장의 시그니의 《トラップアイコン》을 발동시킨다(장에 남는다). `EVENT_TRAP`도 난다 |
| `Duel.PutOnField(c, p, no_play, down)` | `no_play`면 그 시그니의 【出】은 발동하지 않는다. `down`이면 다운 상태로 나온다(「ダウン状態で場に出す」). 시그니를 장에 낸다. 놓을 존은 p가 고른다. 레벨·리미트·한정 조건을 넘으면 못 낸다 |
| `Duel.PutOnFieldAttacking(c, p)` | 「アタックしているシグニとしてダウン状態で場に出す」. 【出】을 처리한 뒤 정면과 배틀하거나 데미지, 「アタックしたとき」는 트리거하지 않는다(WDK-F03-15 FAQ 2) |
| `Duel.SendToLrigTrash(c 또는 g, reason)` | 루리그 트래시로(키를 코스트로 놓기 등) |
| `Duel.Up(c)` | 업한다(동결 상태여도) |
| `Duel.SendToLrigDeck(c 또는 g)` `Duel.PutUnder(host, c 또는 g)` | 루리그 덱으로 / 장의 카드 아래에 놓는다 |
| `Duel.Down(c)` `Duel.Freeze(c)` | 다운 / 동결(동결은 다운하지 않는다) |
| `Duel.AddCoin(p, n)` | 코인을 얻는다(상한 5) |
| `Duel.PlaceGate(zone)` | 【ゲート】를 놓는다. 이미 있으면 false |
| `Duel.HasVirus(zone)` `Duel.PlaceVirus(zone)` `Duel.RemoveVirus(zone)` | 【ウィルス】. 놓기는 이미 있거나 시그니 존이 아니면 false, 치우기는 없으면 false. 치울 때마다 `EVENT_VIRUS_REMOVED` |
| `c:IsInfected()` | 감염 상태(【ウィルス】가 있는 시그니 존에 있다) |
| `Duel.BloodArm(host, card)` | 血晶武装: card(host와 같은 이름의 시그니)를 장의 시그니 host 밑에 놓고 血晶武装状態로. 이미 그 상태가 아니었으면 `EVENT_BLOOD_ARMED`. 못 하면 false |
| `c:IsBloodArmed()` | 血晶武装状態(장을 떠날 때까지. 밑의 카드가 없어져도 유지) |
| `c:IsCross()` | 크로스 상태. 짝이 능력을 잃어도 한쪽이 조건을 채우면 둘 다. 【クロス常】·【クロス出】는 `SetCondition`에서 확인 |
| `c:HasAcceIcon()` `c:IsAcce()` `c:IsPreviousAcce()` `c:GetAcceHost()` | 《アクセアイコン》를 가졌다 / アクセされている / 장을 떠날 때 アクセされていた / 【アクセ】로 붙어 있는 시그니(없으면 nil) |
| `Duel.Acce(c, host)` | c를 host의 【アクセ】로. 시그니 1체에 1장까지라 이미 붙어 있으면 false. 「これにアクセされている…」는 FIELD + `SetRange(LOCATION_ACCE)` + `SetTarget`에서 `GetAcceHost()` |
| `c:HasAttacked()` | 이 턴에 어택했는가(「このターンにアタックしたシグニ」) |
| `c:HasRiseIcon()` | 《ライズアイコン》を持つ(어느 위치든) |
| `c:GetPreviousZone()` `Duel.GetFrontZone(zone)` | 직전에 있던 존 번호 / 정면 존 번호 |
| `c:HasGuardIcon()` | 인쇄된 《ガードアイコン》を持つ |
| `c:HasCrossIcon()` | 《クロスアイコン》を持つ(어느 위치든) |
| `aux.OnePerName(g)` | 같은 카드를 한 장씩만 남긴 그룹. 「それぞれ名前の異なる…N枚」을 트래시·에나에서 고를 때의 후보(중복이 화면에 안 나온다) |
| `c:IsSameName(c2)` | 같은 이름(동명 취급 alias 포함) |
| `c:IsSetCard(SET_X)` | 「カード名に《X》を含む」: 카드군(유프로 SetCard). 상수 `SET_*`는 `script/constant.lua`의 클래스 블록(정의는 `tools/setcodes.json`) |
| `Duel.RegisterEffect(e, p)` | 플레이어에 등록(「このターン、あなたの…」 같은 동적 효과) |

**사용 순서**: 선언(ベット·`SetDeclare` 모드) → 에나 코스트 → 확정(코스트를 실제로 냄) → `SetCost` → `SetTarget` → 처리. 코스트로 트래시에 간 카드도 대상이 될 수 있고, 에나를 떠난 카드는 에나 대상이 아니다(WD05-008 FAQ 2, WD04-007 FAQ 1).

**키**: 메인 페이즈에 루리그 덱에서 코스트(에나·코인)를 내고 키 존에 낸다. 1장까지이고, 2장째를 내면 먼저 키는 루리그 트래시에.

**「…は以下の能力を得る」**: FIELD 효과 `EFFECT_GRANT` + `SetTargetRange` + `SetLabelObject(원형)`. 대상마다 원형을 복제해 부여하고, 부여가 걸려 있는 동안만 그 능력을 가진다(동적).

**피스**: 루리그가 3체일 때 루리그 덱에서 쓴다. 【使用条件】은 `SetCondition`으로 쓴다. 쓴 뒤에는 게임에서 제외된다.

## aux (`script/utility.lua`)

코어가 카드 스크립트보다 먼저 읽는다. 같은 판정이 카드 3장 이상에 나오면 여기로 뽑는다(사용자와 정한 뒤).

| 함수 | 설명 |
| --- | --- |
| `aux.BloodArm(tp, c, loc)` | 「それを血晶武装［loc］する」: loc에서 c와 같은 이름의 시그니 1장을 골라 밑에. 패·덱은 안 골라도 되고, 덱이면 그 뒤 섞는다. 놓았으면 true |
| `aux.AddPower(e, tc, v)` | 「ターン終了時まで、それのパワーを＋N/－Nする」: 대상 고정([まで]) 지속 효과를 만들어 건다 |
| `aux.SearchToHand(tp, filter, max)` | 「デッキから…を探して公開し手札に加え、デッキをシャッフルする」: 덱 전부 보기 → 0~max장 공개·패 → 섞기. 패에 넣은 묶음을 돌려준다 |
| `aux.RevealFromHand(tp, filter, n)` | 「手札から…をN枚公開する」: 0장 또는 N장(비공개 영역이라 안 해도 된다). n이 nil이면 「好きな枚数」. 공개한 묶음(패의 【自】가 트리거한다) |
| `aux.ToDeckTopInOrder(tp, g)` | 「好きな順番でデッキの一番上に戻す」: 처음 고른 카드가 맨 위 |
| `aux.ToLifeTopInOrder(tp, g)` | 「好きな順番で(ライフクロスの)一番上に戻す」: 처음 고른 카드가 맨 위. 「加えられた」가 아니다 |
| `aux.BasePower(c, power, con)` | 「(…かぎり)このシグニの基本パワーは N になる」([の間] 【常】). con(e) → bool, 없으면 항상 |
| `aux.BasePowerWhileClass(c, race, power)` | 「あなたの場に他の＜X＞のシグニがあるかぎり、このシグニの基本パワーは N になる」([の間] 【常】). race는 `RACE_*` |
| `aux.Class(sys, race)` | 클래스 코드 하나 |
| `aux.ClassFilter(sys, race)` | 「＜…＞のシグニ」 필터 함수(시그니이고 `IsClass(sys, race)`). `aux.ClassFilter(0, RACE_YUGU)`, `aux.ClassFilter(SYS_SEIZOU, 0)` |
| `aux.ClassCount(g)` | 서로 다른 클래스 수(「クラスが合計Ｎ種類以上」) |
| `aux.DistinctClasses(g)` | 카드마다 서로 다른 클래스를 하나씩 맞출 수 있는가(「それぞれ異なるクラスを持つ」) |
| `aux.NoCommonClass(g)` | 어느 두 장도 같은 클래스가 없는가(「共通するクラスを持たない」) |
| `aux.Ability(id, n)` | 효과 설명 번호: 카드 텍스트의 n번째 능력(0부터, 최대 14) |
| `aux.Stringid(id, n)` | 효과 설명 번호: str n번(0부터, 최대 15). 모드 ①②가 0·1 |
| `aux.STR.<key>` · `aux.SysString(n)` | 「ＡするかＢする」는 예/아니오(`SelectYesNo`)로 묻지 않고 이 선택지로 묻는다(예/아니오는 「してもよい」·「…ないかぎり」에만. 케이스가 막는다). 목록은 `tools/strings.json`의 `_common`. 여러 카드가 같이 쓰는 선택지(`tools/strings.json`의 `_common`, 예약 cid 999990부터): `TO_HAND` `TO_FIELD` `TO_ENA` `DRAW1` `ENA_CHARGE1` `WHITE` `RED` `BLUE` `GREEN` `BLACK` `YOU` `OPPONENT` `DISCARD1` `OPP_DISCARD1` `PAY_C` `FEZONE_WHITE` `FEZONE_RED` `FEZONE_BLUE` `FEZONE_GREEN` `FEZONE_BLACK`(フェゾーネマジック 5종). 카드마다 strings.json에 같은 문장을 넣지 않는다. 예: `Duel.SelectOption(tp, x, aux.STR.TO_HAND, aux.STR.TO_FIELD)` |
| `aux.SetCostBy(e, f)` | 사용(그로우) 코스트를 `f(e,tp,base)` → `"{R}{C}"`로 정한다. base = 다른 카드의 감소까지 뺀 코스트. f는 무엇이든 볼 수 있다. `Duel.ReduceCost(base,"{U}",n)`과 함께 |
| `aux.Discard(p, n)` | 「手札をＮ枚捨てる」: p가 고르고 모자라면 있는 만큼. 버린 장수 |
| `aux.DiscardCost(n, filter)` | 「手札をＮ枚捨てる」 코스트: `e:SetCost(aux.DiscardCost(1))` |
| `aux.ArtsDiscount(e, col, sym)` | 「このアーツを使用する際、あなたのルリグデッキから＜色＞のアーツ１枚をルリグトラッシュに置いてもよい。そうした場合、このアーツの使用コストは《色×3》減る」: e에 SetMinCost·SetDeclare·SetCost를 건다. `aux.ArtsDiscount(e1, COLOR_WHITE, "{W}{W}{W}")`(WX24-P2 ウィッシュ) |
| `aux.EnaTrashCost(n, filter)` | 「エナゾーンから(…の)カードＮ枚をトラッシュに置く」 코스트: `e:SetCost(aux.EnaTrashCost(2, aux.IsDissona))` |
| `aux.GrantKeyword(e, tc, code, reset)` | 「ターン終了時まで、…を得る」(키워드·어택 불가 등). reset 기본 = 턴 종료 시 |
| `aux.ExcavateToHand(tp, n, filter, min, max, hidden)` | 덱 위 n장을 공개(hidden이면 자기만 봄)해 min~max장을 패에. 고른 묶음과 나머지를 돌려준다(나머지는 부른 쪽이 옮긴다) |
| `aux.BanishPowerTarget(n)` · `aux.BanishOp` · `aux.BanishPowerLimit(e, n)` | 「対戦相手のパワーＮ以下のシグニ１体を対象とし」 대상 지정 · 대상 바니시 처리 · 그 Ｎ(《羅石　オリハルティア》가 있으면 7000 → 15000. 직접 대상을 고르는 스크립트도 이것을 쓴다) |
| `aux.SetBaseCostBy(e, f)` · `Duel.ModifyCost(c, cost, p)` | 「このカードの基本コストは…になる」: f(e,tp) → 새 기본 코스트(아니면 nil). 다른 효과의 감소·増える는 그 뒤(WX03-005 FAQ 1) · cost에 다른 효과의 코스트 수정을 적용 |
| `aux.OtherColorCount(h, tp)` | 「あなたの場にある他のシグニが持つ色が合計Ｎ種類」(무색은 세지 않는다) |
| `EFFECT_FLAG_NO_NEW` · `EFFECT_FLAG_HAS` | EFFECT_LOSE_KEYWORD(+LOSE_TIMED)의 「新たに得られない」: 뒤에 「得る」로 준 것도 잃는다 · 키워드를 주는 효과가 「…を持つ」(나온 순서로만 정한다, WX19-002 FAQ 13) |
| `aux.SelfDownCost` | 「《ダウン》」 코스트: `e:SetCost(aux.SelfDownCost)`(업 상태의 자신을 다운) |
| `aux.EnaChargeOp(n)` | 【エナチャージＮ】 처리 함수. `e:SetOperation(aux.EnaChargeOp(1))`. 조건은 `SetCondition`으로 따로 붙인다 |
| `aux.Search(tp, filter, max)` · `aux.ShuffleDeck(tp)` | 「デッキから…を探して」 고른 묶음만 돌려준다(0~max장) · 「デッキをシャッフルする」. 예: `Duel.SendToEna(aux.Search(tp,f,1)) aux.ShuffleDeck(tp)` |
| `c:IsLevelBetween(lo, hi)` · `aux.RefLevel(tp, c)` | 덱·패·트래시의 카드 레벨을 볼 때(`EFFECT_ANY_LEVEL`까지 친다) · 레벨로 처리가 갈릴 때 그 레벨(고를 수 있으면 묻는다) |
| `Duel.Soul(c, host)` · `c:GetSoul()` · `c:GetAttachedGroup()` · `LOCATION_SOUL` · `EVENT_UNDER_LEFT` | 「…をそれの【ソウル】にする」: 루리그 카드(루리그의 아래 카드·루리그 트래시 등)를 장의 시그니에 붙인다(1체에 1장, 됐으면 true) · 붙은 【ソウル】(없으면 nil) · 붙은 카드 전부(【アクセ】·【チャーム】·【ソウル】) · 「このカードが【ソウル】として付いているシグニは…」의 SetRange(호스트는 `c:GetHost()`) · 「ルリグ１体の下からカード１枚が移動したとき」(eg = 그 카드, ep = 루리그의 컨트롤러, 엑시드·【ソウル】 모두) |
| `Duel.Awaken(c)` · `c:IsAwakened()` | 「このシグニは覚醒する」: 장의 앞면 시그니를 覚醒状態로(장을 떠나거나 뒷면이 되면 풀린다, WXDi-P05-041 FAQ 1). 이미 그 상태면 false |
| `Duel.PlaceHastur(zone)` · `Duel.GetHastur(zone)` | 「シグニゾーン１つに【ハスターリク】１つを置く」: 시그니 존의 표식(카드가 아니다, 여러 개 놓인다) / 그 존의 개수. 【ハスターリク】의 【自】는 놓은 스크립트가 플레이어 효과로 건다(WXDi-P05-016) |
| `aux.EVENT_KEYWORD_GAINED + code` | 「…を得たとき」: `aux.GrantKeyword`로 장의 시그니가 키워드를 얻었다(eg = 그 시그니) |
| `Duel.AnnounceClass(p, full)` · `WX_HINT_CLASS` | 「クラス１つを宣言する」 → 클래스 코드(系統 << 16 \| 種族). 선택지는 이 대전의 카드가 가진 클래스. `full`이 아니면 種族만(＜天使＞ = ＜精像：天使＞·＜奏像：天使＞ 모두, PR-Di027 FAQ. `c:IsClass(cls >> 16, cls & 0xffff)`로 찾는다), `full`이면 「：」 앞까지(「宣言されたクラスを得る」 WX25-P1-058 FAQ 1). API 3.37 |
| `Duel.GetChainPlayer()` · `Duel.UseAs(c)` · `EFFECT_NEGATE_NEXT_ATTACK` label 1 · `EFFECT_MUST_ATTACK` label 1 · 검색 범위 `LOCATION_UNDER`·`SOUL`·`ACCE` | 지금 처리 중인 효과의 플레이어(없으면 nil. 「あなたの能力か効果によって…参照する場合」 WXDi-P05-004) · 그 동안 처리 중인 효과를 c의 효과로(【シャドウ】·「効果を受けない」·`GetReasonCard`. nil이면 원래대로, 「センタールリグは…使用する」 WX26-CP1-101) · 「次にシグニがアタックしたとき」(루리그 어택은 무효로 하지 않는다, WXDi-P02-079) · 「他のシグニより先にアタックしなければならない」(WXDi-P06-042 FAQ 2). 어택 코스트가 드는 시그니는 강제가 아니다(FAQ 3) · `GetMatchingGroup`·`SelectTarget` 등의 범위에 넣으면 시그니에 붙은 카드(아래·【ソウル】·【アクセ】)도(WX24-P4-022 FAQ 2. 예전에는 늘 비어 있었다). 정면 강제(EFFECT_MUST_FRONT)는 코스트가 드는 칸·잠긴 칸을 강제하지 않는다(WXDi-P03-043 FAQ 4). API 3.38 |
| `Duel.SetLayer(c, layer, p, zone)` · `Duel.OpenLayer(c)` · `Duel.GetLayerCard(zone, layer)` · `c:GetLayer()` · `LAYER_*` · `LOCATION_FACEDOWN` · `EVENT_FACEDOWN_SET`·`OPENED` | 시그니 존 뒷면 층. 층 0 【トラップ】·1 【シード】·2 【マジックボックス】(코어 룰, 기존 SetTrap·SetSeed·SetMagicBox), 3 `LAYER_FACEDOWN` = 효과로 뒷면이 된 카드(용어집 「効果で裏向きになったカード」), 100부터 오리카 층(번호는 팩마다 겹치지 않게, 예: cid 블록 번호 × 100 + n). 공통 룰: 층마다 한 장, 새로 놓으면 원래 것은 앞면으로 트래시, 시그니가 아니다, 놓은 사람과 원래 보던 사람은 앞면을 안다. `SetLayer`는 3번 이후 층만(zone이 없으면 p가 고른다) → `EVENT_FACEDOWN_SET`(ev = 층). `OpenLayer`는 그 자리에서 앞면(시그니면 그 존의 시그니, 【出】 없음, 존에 시그니가 있으면 false, 시그니가 아니면 앞면으로 트래시) → `EVENT_FACEDOWN_OPENED`. `LOCATION_FACEDOWN` = 3번 이후 층 전부(검색 범위·IsLocation·이전 위치). 여는 방식 등 층마다의 규칙은 스크립트가 이벤트로 만든다. C API `wx_query_layers`, MSG_MOVE kind 7(host = 층 번호), 카드 flags 8192. API 3.39 |
| `aux.AddLeaveReplace(c, desc, op, con, field)` · `EFFECT_LEAVE_GUARD` label 3 · `Duel.GetLeaveGuards(c, reason)` | 「このシグニが場を離れる場合、代わりに…してもよい」: 원인을 가리지 않는다(내·상대 효과, 배틀, 룰 처리의 파워 0·시그니 수·레벨/리미트·한정 조건 트래시). 코스트로 떠나는 것도 묻는다(텍스트가 「効果によって」면 label 3이 아니다, 사용자 결정 2026-12-14). 묻고 나서 op(e, c). 배틀·룰의 바니시는 바니시는 한 것이고 떠나는 곳만 바뀐다(【ランサー】 발동, 용어집 ランサー 例２). 대신하는 처리 안에서 같은 카드가 또 떠나도 다시 묻지 않는다. field = {range, target}이면 다른 카드를 지키는 FIELD 효과(【アクセ】 등). label 없음·1은 예전대로 「対戦相手の効果によって」, label 2는 배틀만. API 3.40 |
| `c:GetUnderGroup()` `Duel.Exclude(g)` `Duel.GetCrushedCount(p)` | 밑의 카드 · 게임에서 제외 · 이 턴에 크러시된 p의 라이프 수 |
| `aux.EichiCon(n)` | 「英知=Ｎ」 조건: `e:SetCondition(aux.EichiCon(7))` |
| `Duel.SkipTurn(p)` | 「次の…ターンをスキップする」 |
| `Duel.Charm(c, host)` `c:GetCharm()` | 【チャーム】으로 붙인다(1체에 1장) / 붙은 【チャーム】(없으면 nil). 바니시 대체는 `EFFECT_CHARM_GUARD` |
| `Duel.AddSubscribers(p, n)` `Duel.GetSubscribers(p)` | 「登録者数をN万人得る」(만 명 단위) / 지금 登録者数(용어집: 登録者数). 「…万人を達成している」는 `>=` |
| `c:IsPuppet()` `EFFECT_ADD_LRIG_TYPE` | 傀儡状態(주인이 아닌 플레이어의 장에 있다). 상대 카드를 `Duel.PutOnField(c, tp)`로 내 장에 내면 그렇게 되고, 장을 떠나면 대신 주인의 트래시로 / 「ルリグタイプを追加で得る」(루리그에, value = 루리그 타입 ID) |
| `Duel.Beat(c 또는 g)` `LOCATION_BEAT` `EVENT_BEAT` | 「…を【ビート】にする」: 주인의 【ビート】(공개 존 `beat`)로. 턴 끝에 패를 6장으로 버리는 것과 같은 때 전부 트래시(용어집: ビート). 《ビートアイコン》［…］ 조건은 `aux.BeatCon(f)`(f(g) → bool), ［レベル１～４が各１枚以上］는 `aux.BeatLevels` |
| `Duel.SelectModes(p, min, max, desc, …)` | 모드 여러 개. 고른 번호의 표(작은 번호부터) |
| `Duel.GetPhase()` `Duel.SetLrigType(c, LRIG_X)` | 지금 페이즈 / 게임을 시작할 때 고른 루리그 타입(`EVENT_OPEN`의 처리) |
| `aux.DistinctLevels(g)` | 「それぞれレベルの異なる」 |
| `Duel.IsAttackGuarded()` · `Duel.IsAttackDamaged()` | `EVENT_ATTACK_END`에서: 그 루리그 어택의 대미지를 모두 【ガード】했는가(무효는 아니다) · 그 어택으로 상대에게 대미지를 줬는가(【ランサー】 크러시는 아니다) |
| `EVENT_BATTLE` · `EVENT_BATTLE_END` | 「バトルしたとき」: 배틀이 정해졌을 때, 처리한 뒤 실제 배틀(그 사이 떠난 시그니는 배틀하지 않는다) · 「バトル終了時」: 배틀 결과까지 끝난 뒤(배틀로 떠났어도 그 직전 능력으로) |
| `EVENT_BECAME_DOWN` | 「ダウン状態になったとき」: 효과·코스트·어택으로 업에서 다운이 됐다(다운 상태로 나온 것은 아니다). `EVENT_DOWN`은 `Duel.Down`만 |
| `c:GetPreviousPower()` · `c:IsPreviousCharmed()` · `c:IsLimitOk(p)` | 장을 떠나기 직전의 파워 · 떠날 때 【チャーム】이 붙어 있었다 · p의 센터 루리그로 한정 조건이 맞는가 |
| `EFFECT_COIN_TECH_TWICE` · `EFFECT_COIN_TECH_COST_DOWN` | 「…が持つコイン技の《ゲーム１回》を《ゲーム２回》にし」(플레이어에, target = 그 루리그) · 「次に使用するコイン技の使用コストは《コイン×N》減る」(플레이어에, value = N. 다음 コイン技를 쓰면 사라진다) |
| `EFFECT_NO_PUT_NONHAND` value 1 | 「自分のシグニの効果によってシグニを新たに場に出せない」(패에서도) |
| `aux.AbilityGroup(c)` · `aux.SameAbility(g)` · `aux.ABILITY_GROUPS` | 「能力が同じシグニ」(WXK05-029): 텍스트 칸이 모두 같은 시그니 묶음 번호(없으면 nil) · g가 모두 같은 묶음인가 · 묶음 표(`tools/ability_groups.py <전체 DB>`가 utility.lua에 만든다. 능력 없는 시그니도 한 묶음, 오리카는 손으로 더한다) |
| `Duel.SetTrap(c, p, zone)` `Duel.OpenTrap(c)` `Duel.GetTrap(zone)` `c:HasTrapIcon()` | 【トラップ】 설치(존은 p가 고른다. zone을 주면 그 존에: 「それがあったシグニゾーンに」) / 표면으로 하고 발동 / 그 존의 것 / 《トラップアイコン》를 가졌다. 능력은 `SetType(EFFECT_TYPE_TRAP)`, 위치는 `LOCATION_TRAP`, 발동하면 `EVENT_TRAP` |
| `Duel.UseFree(c, p)` | 「コストを支払わずに(…手札にあるかのように)使用する」: 상대 패·덱의 스펠, 루리그 덱의 아츠도. 왼쪽 위 코스트·베트·앙코르 없음, 한정 조건은 보지 않는다. 사용하면 true |
| `Duel.SwapSigni(a, b또는zone)` · `Duel.GetPaidEna()`(【出】·【自】의 에나 코스트도) · `Duel.IsPlayerAffected(p, code)` · `Duel.GetBattleOpponent()` · `c:HasTiming(t)` | 두 시그니 자리 바꾸기(같은 객체) · 사용 코스트로 낸 에나 · 플레이어에 걸린 효과 |
| `EFFECT_SIGNI_LIMIT` `EFFECT_DRAW_PHASE_COUNT` `EFFECT_MOVE_REDIRECT` + `aux.REDIRECT.ZERO_TO_TRASH` `EFFECT_DOUBLE_MINUS` `EFFECT_NO_REMOVE` `EFFECT_NO_NEGATE` | WX04 플레이어 효과(값은 effect.h). `EFFECT_DOUBLE_MINUS`는 플레이어(그 플레이어의 시그니가 상대 시그니에 거는 것)나 카드(그 카드에 걸리는 것)에 걸고, 코어가 파워 마이너스를 등록할 때 2배로 한다 |
| `EFFECT_ATTACK_COUNT`(플레이어에, 값 1) `EFFECT_NO_MOVE`(`NOMOVE_BOUNCE`) `EFFECT_NO_DOWN_BY_OPP` `EFFECT_NO_DAMAGE` + `aux.DAMAGE.OPP_LRIG_ATTACK` | 시그니 어택 스텝에 합계 1번 / 장에서 패로 돌아가지 않는다 / 상대 효과로 다운하지 않는다 / 상대 루리그가 대미지를 주지 않는다 |
| `Duel.GetBanishedCount(p)` `Duel.FireLifeBurst(c, p)` `c:GetCrossPartners()` | 이 턴에 바니시된 p의 시그니 수 / 그 카드의 라이프 버스트를 p가 발동(p 기본 = 주인. 「あなたは…発動させる」면 tp) / 크로스 짝 cid 표 |
| `EFFECT_DRIVE_ATTACK` `EFFECT_IGNITION_COST_UP` 값 `EFFECT_GAIN_ABILITIES`(`LOCATION_LTRASH`) + `SetTarget` `c:IsPreviousAcceCard()` | 드라이브 상태의 루리그도 어택한다 / 값(함수)이 있으면 그 횟수만큼 더한다 / 그 루리그의 【起】만 / 직전에 【アクセ】로 붙어 있었다 |
| `aux.LEAVE_GUARD_OPS[cid]` | `EFFECT_LEAVE_GUARD`의 대체 행동이 파워 －가 아닐 때 `function(ge, c)` |
| `EVENT_TO_LTRASH`(엑시드 코스트면 r에 `REASON_EXCEED`) `EVENT_SIGNI_MOVED` | 루리그 트래시에 놓였다 / 장의 시그니가 효과로 다른 존으로(`Duel.SwapSigni`) |
| `EFFECT_GAIN_ABILITIES`(아래 루리그) `EFFECT_GUARD_ICON` 값 -1 `EFFECT_NO_OPP_POWER`(카드에) `EFFECT_CANNOT_LOSE` | 아래 루리그의 【起】를 가진다 / 【ガード】를 잃는다 / 그 카드에 상대가 주는 파워 증감 무시 / 이 턴 패배하지 않는다 |
| `EFFECT_SET_BASE_LEVEL` · `EFFECT_SET_BASE_LIMIT` | 「基本レベル・基本リミットは…になる」: 인쇄된 값 대신 value를 바탕으로 하고 다른 수정은 그 위에(여럿이면 나중 것). WXK03-003A |
| `EFFECT_NO_GAIN_ABILITY` · `EFFECT_NO_LOSE_ABILITY` | 「能力を新たに得られない」(용어집): 계속 주는 부여는 막고, 한 번 준 것은 이 효과보다 나중 것만 막는다(「効果を受けない」로 막지 못한다) · 「能力を失わない」. value 1 = 「対戦相手の効果によって」 |
| `EFFECT_MULTI_KEY` | 「あなたはキーを好きな枚数場に出すことができる」(FIELD를 플레이어에, `SetTargetRange(1,0)`). value = 최대 장수(0 = 몇 장이든, 「２枚まで」면 2). 없으면 새 키를 낼 때 먼저 것을 치우고, 효과가 사라져 키가 여러 장이면 룰 처리로 1장만 남긴다 |
| `EFFECT_GAIN_ABILITIES` | 「このカードの下にある / ルリグトラッシュにある…の…能力を得る(持つ)」(SINGLE, `SetRange` = 가진 쪽이 있어야 하는 곳, 기본 루리그 존). `SetTargetRange(LOCATION_LTRASH,0)`이면 자기 루리그 트래시에서, 아니면 이 카드 아래에서 가져온다. 값 = 얻는 `ABILITY_*`(0이면 【起】), `SetLabel(1)`이면 한정 조건도(각각 맞아야 한다), `SetTarget` (e,c) = 가져오는 카드 필터(「ルリグの」면 `x:IsType(TYPE_LRIG)`). 【出】은 얻지 않는다 |
| `Duel.UseFree(c, p, pay)` | `pay`면 코스트를 내고 쓴다(타이밍은 무시) |
| `EFFECT_CANNOT_GROW` | 「グロウできない」(플레이어에, 효과로 그로우하는 것도) |
| `EFFECT_MOVE_REDIRECT` + `aux.REDIRECT.RESONA_TO_LTRASH` `Duel.IsExtraTurn()` | 바니시되는 레조나가 루리그 덱 대신 루리그 트래시로 / 지금 턴이 추가 턴인가 |
| `e:SetCheck(f)` + `SetExceedCost(n)` | 「エクシード１（白のカード）」: 아래 카드 n장 조합 `(g) → bool`. `EFFECT_REDUCE_COST`는 그로우 코스트에도 걸린다 |
| `Duel.NegateSpell(false, true)` | 打ち消した 스펠이 트래시에 놓인 뒤 이 효과의 플레이어가 코스트 없이(한정 무시) 써도 된다(WX07-014) |
| `EFFECT_INVERT_POWER`(`POWER_INVERT_PLUS`, 플레이어에) `EFFECT_MOVE_REDIRECT` + `aux.REDIRECT.KILL_TO_TRASH` `EFFECT_SKIP_PHASE`(`STEP_SIGNI_ATTACK`) `EFFECT_SKIP_PHASE`(`STEP_LRIG_ATTACK`) | 상대 시그니에 상대가 주는 ＋를 －로 / 이 시그니가 바니시하면 트래시로 / 시그니·루리그 어택 스텝 스킵(플레이어에). `EFFECT_REDUCE_COST`의 값이 음수면 코스트 증가 |
| `EVENT_FROZEN` | 효과로 동결 상태가 됐다(eg = 그 카드, ep = 컨트롤러) |
| `g:Merge(o)` | o의 카드를 g에 더한다(같은 카드는 한 번) |
| `EFFECT_IMMUNE` 값의 4번째 인자 | 라이프 버스트(가 처리 중에 만든 효과 포함)인가: `function(e,sc,sp,burst)` |
| `EFFECT_NO_DAMAGE` · `aux.DAMAGE.*` `EFFECT_ZONE_LOCK` `EFFECT_ADD_PAY_COLOR` | 「ダメージを受けない」(FIELD를 플레이어에): `SetTarget(e, c)` = 데미지를 주는 카드 필터, value(e, src, by, attack, p) = 그 밖의 조건, `EFFECT_FLAG_NEXT_USE` = 「次にダメージを受ける場合、代わりに」(한 번), 횟수 제한(【常】)이면 그 횟수. 계속되는 것을 먼저 쓴다. 미리 만든 값: `aux.DAMAGE.OPP_EFFECT`(상대의 효과) · `SIGNI` · `LRIG`(루리그의 효과 데미지도) · `OPP_LRIG` · `OPP_LRIG_ATTACK`(상대 루리그의 어택) / 그 시그니 존에 새로 배치 금지(플레이어에, 값 = 존 번호. 함수면 (e, 놓을 카드) → 존 번호 또는 -1: 「中央のシグニゾーンにレベル３以上のシグニを」 WXDi-P14-068. 효과로 내기·`Duel.MoveSigni`·`Duel.SwapSigni`도 막는다) / 에나·`EFFECT_PAY_AS_ENA`의 카드가 그 색으로도 낼 수 있다(SINGLE·FIELD로 카드에, 값 = 색. 「《赤》か《青》を支払う際、代わりに《白》」 = FIELD `(LOCATION_ENA,0)` + `SetTarget` 백 + 값 赤\|青) |
| `EFFECT_NO_MOVE`(`NOMOVE_SELF_TRASH`) | 「自分でこのシグニを場からトラッシュに置くことができない」(SINGLE): 리무브·자기 코스트·효과·출현 조건을 막는다. 룰 처리(레벨·리밋·체수 제한)는 된다 |
| `c:GetResonaMaterials()` · `REASON_LANCER` | 레조나가 출현 조건으로 트래시에 둔 카드의 cid 표 · 【ランサー】 크러시의 `EVENT_CRUSHED` r |
| `aux.RevealTop(tp, n, p)` | 「(p의)デッキの上からカードをＮ枚公開する」·「デッキの一番上を公開する」: 덱 위 n장을 공개한 그룹(p 기본 = tp). 자기 덱이면 《グリッド》 +1. 「それ」는 그룹의 카드마다 처리한다 |
| `aux.RevealCount(tp, n)` · `EFFECT_REVEAL_PLUS` | 덱 위 n장 공개 장수(「１枚多く公開してもよい」면 묻는다). 덱 위 1장 공개 스크립트는 아직 안 쓴다 |
| `Duel.Damage(p)` `Duel.GetDownLog(p)` · `EVENT_ARTS_HIT` | 효과로 대미지 / 이 턴 메인 페이즈에 다운된 카드 표 · 장의 시그니가 상대 아츠의 효과를 받았다 |
| `Duel.ExtraTurn(p)` `Duel.EndTurn()` `c:HasAbility()` `Duel.Crush(p, n, refill, no_burst)` `Duel.Down(c, reason)` | 추가 턴 / 턴 종료 / 능력을 가졌나 / 버스트 없는 크러시 / 다운(`EVENT_DOWN`. 코스트면 r에 `REASON_COST`) |
| `EFFECT_GAIN_ABILITIES`(`LOCATION_LTRASH`) `EFFECT_IGNORE_LIMIT` `EFFECT_NO_HAND_ADD` `EFFECT_NO_OPP_POWER` `EFFECT_NEGATE_NEXT_ATTACK` · `EVENT_DOWN` `EVENT_GUARDED` `EVENT_NEGATED` | WX05(값은 effect.h·event.h) |
| `Duel.GrowByEffect(c, p, no_play, strict)` | 「グロウコストを支払わず…グロウする」: 센터를 c로(같은 레벨도, 공통 루리그 타입은 필요, 다운이면 다운으로). no_play면 【出】이 발동하지 않는다. strict면 통상 그로우 조건(레벨이 하나 위)을 지키고 체크 존의 뒤집은 카드로도 된다(WXDi-P16-001A FAQ 2) |
| `EFFECT_GROW_COST_ZERO` · `EFFECT_POWER_WATCH`·`EVENT_POWER_REACHED` | 그로우 코스트 《無×0》(플레이어에, target = 그 루리그) · 「パワーがN以上になったとき」(SINGLE 값 N, 넘을 때 이벤트) |
| `Duel.GetTurnCount()` | 게임의 몇 번째 턴인가(「次のあなたのターン」을 셀 때) |
| `Duel.SetSeed(c, p, zone)` `Duel.Bloom(c)` | 【シード】로 낸다(존은 p가 고른다. zone을 주면 그 존에) / 開花する(같은 존에 시그니가 있으면 false). 위치는 `LOCATION_SEED`, 개화하면 `EVENT_BLOOM`. 장에 새로 나온 것이 아니다 |
| `aux.AddDecore(c, desc)` · `EVENT_ACCE` | 【デコレ】 · 「このシグニに【アクセ】が付いたとき」(eg = 붙은 쪽) |
| `Duel.NegateSpell(true)` `EFFECT_CANNOT_USE` `EFFECT_BANISH_IMMUNE` | 「打ち消し、トラッシュから手札に戻す」 / 「…を使用できない」(플레이어에) / 「…の効果によってバニッシュされない」(값은 `EFFECT_IMMUNE`과 같다) |
| `Duel.CanPutAll(g, p)` | 이 시그니들을 한꺼번에 낼 수 있는가(빈 묶음은 늘 true) |
| `EVENT_COIN_PAID` · `EFFECT_COIN_USE_LIMIT` · `EFFECT_DAMAGE_SUBSTITUTE`(플레이어에, label) | 《コインアイコン》을 냈다(ep = 낸 플레이어, ev = 장수. 한 번에 낸 것은 1번, WXDi-P15-069 FAQ 1) · 「…《コインアイコン》をスペルとシグニにしか支払えない」(플레이어에, value = 낼 수 있는 카드 종류 `TYPE_*`. 그 밖의 카드의 코인 코스트·ベット·`Duel.PayCoin`에는 코인이 없는 것으로 본다) · 「次にダメージを受ける場合、代わりにデッキの上からカードをN枚トラッシュに置く」(`Duel.RegisterEffect`로 handler 없이, label = N. 반드시·한 번, 덱이 N장 미만이면 대신하지 못하고 걸린 것은 모두 끝난다, WXDi-P15-041 FAQ 2) |
| `Duel.SameTeam(p)` · `c:IsTeam()` · `EFFECT_DOUBLE_MINUS`(플레이어에) value 1 · 피스/クラフト | 루리그 3체가 같은 팀인가(「ルリグ３体が同じチームの場合」) · 인자 없이 팀 표기가 있는가(시그니는 텍스트의 「【チーム】＜X＞」, build_db) · 「あなたの効果によって…－される場合、代わりに２倍」(시그니가 아닌 효과도, WXDi-P16-007) · TYPE_PIECE+TYPE_CRAFT는 루리그가 3체가 아니어도 루리그 덱에서 쓴다(WXDi-P16-TK01) |
| `EFFECT_SHOOT` · `Duel.PlaceLimitUpper(p)` · `Duel.HasLimitUpper(p)` · `EFFECT_LANCER`·`EFFECT_S_LANCER`의 값 · `Duel.GainBarrier(p, kind, -n)` | 【シュート】(키워드, 인쇄는 SINGLE + `SetRange(LOCATION_SIGNI)`, 부여는 `aux.GrantKeyword`): 이 시그니와의 배틀로 바니시되는 상대 시그니는 에나 대신 트래시(바니시는 한 것, WX24-P1-039 FAQ 1) · 「ルリグゾーンに【リミットアッパー】１つを置く」(1개까지, 놓았으면 true): 장의 루리그가 1체이고 레벨 3 이상이면 リミット＋2(WX24-P1-031 FAQ 1) · 값 함수 `(e, 바니시하는 시그니)` → bool이면 「【ランサー（パワー5000以下のシグニ）】」(WX24-P1-072) · 음수면 「【シグニバリア】１つを失う」(있는 만큼) |
| `EVENT_PHASE_END + PHASE_ATTACK` · `GUARD_COST_ENA_ALT` · `c:IsEnteredThisTurn(p)` · `Duel.GetLeftFieldThisPhase(p)` | 「アタックフェイズ終了時」: 루리그 어택 스텝·가드 스텝이 끝나고 엔드 페이즈 직전(「このアタックフェイズを終了する」로 끝나도, WX24-P2-075 FAQ 1) · 「【ガード】する際、《ガードアイコン》を持つカードを１枚捨てる代わりにエナゾーンから…１枚をトラッシュに置いてもよい」: `EFFECT_GUARD_COST` FIELD `(1,0)` + `SetLabel(GUARD_COST_ENA_ALT)` + `SetTarget` = 그 에나 카드(WX24-P2-026) · p를 주면 「このターンにpの効果によって場に出ていた」(WX24-P2-064) · 이 페이즈에 장을 떠난 p의 시그니(지금 어디 있든, 「そのアタックフェイズの間に…場を離れていた」 WX24-P2-075) |
| `Duel.SetMagicBox(c, p, zone)` · `Duel.GetMagicBox(zone)` · `Duel.OpenMagicBox(c)` · `Duel.TrashMagicBox(c)` · `LOCATION_MAGICBOX` · SetCost가 있는 `EFFECT_DAMAGE_SUBSTITUTE` · `EVENT_EFFECT_TO_TRASH` | 【マジックボックス】: 설치(존은 p가 고른다. 있던 것은 앞면으로 트래시에) · 그 존의 것(없으면 nil) · 「表向きにしてシグニにする」(【出】 없음, 존에 시그니가 있거나 시그니가 아니면 false) · 「表向きにしトラッシュに置く」. 중身은 카드 함수로 본다(`b:IsLifeBurst()` 등) · 「ダメージを受ける場合、代わりに…してもよい」: 플레이어에 FIELD `(1,0)` + `SetCost`(chk==0이면 할 수 있는가, 아니면 대신하는 행동). 할 수 있으면 묻는다(WX24-P3-005·043) · 「効果１つによってトラッシュにカードが置かれたとき」: 효과 하나가 끝날 때 그 효과로 트래시에 간 카드를 모아 한 번(eg, rp. 에나 지불은 아니다, WX24-P3-007) |
| `EFFECT_ADD_NAME` · `EVENT_MAGICBOX_OPENED` · `EFFECT_NO_ATTACK_NEGATE` · `EFFECT_CRUSH_SUBSTITUTE` · `GUARD_COST_ANY_HAND` · `EFFECT_MOVE_REDIRECT` + `EFFECT_FLAG_NEXT_USE` | 「このルリグはあなたのルリグトラッシュにある…と同じカード名としても扱う」: SINGLE + `SetRange` + `SetTarget(e, l)` = 자기 루리그 트래시의 그 카드. `c:IsCardName`·같은 이름 판정에 그 이름도 들어간다(능력은 `EFFECT_GAIN_ABILITIES`로 따로, WX24-P4-011~025) · 효과로 【マジックボックス】가 앞면이 됐다(`OpenMagicBox`·`TrashMagicBox`, eg = 그 카드, rp) · 「あなたの効果によってシグニのアタックは無効にならない」(플레이어에): 그 플레이어의 효과가 부른 `Duel.NegateAttack`을 무시(WX24-P4-016) · 「ライフクロスが…によってクラッシュされる場合、代わりに…してもよい」(플레이어에, `SetCost` + `SetTarget(e, 크러시하는 카드)`): 데미지·【ランサー】의 크러시 직전에 묻는다. 【ダブルクラッシュ】도 한 번에(WX24-P4-009) · 「《ガードアイコン》を持つカードを１枚捨てる代わりに手札を１枚捨ててもよい」: `EFFECT_GUARD_COST` label, value 1 · 「次に…場合、代わりに」: 한 번 쓰면 사라진다 |
| `EFFECT_ASSASSIN`의 값 · `EFFECT_NO_BLOCK` · `EFFECT_USE_FROM_TRASH` · `EFFECT_ASSIST_ATTACK` · label 장수 `EFFECT_DAMAGE_SUBSTITUTE` + `SetTarget` · `GUARD_COST_ANY_HAND` + `SetTarget` · `EFFECT_LEAVE_GUARD` label 1 | 값 함수 `(e, 정면 시그니)` → bool이면 「【アサシン（パワー10000以下のシグニ）】」(WX25-P1-044) · 「このシグニは、正面にアタックしている対戦相手のシグニとバトルしない」(SINGLE, TK6) · 「このターン、あなたはそれら(트래시의 스펠)を使用してもよい」(스펠에 SINGLE, value = 쓸 플레이어. 코스트는 낸다, 022) · 「このターン、あなたはレベル１以上のアシストルリグでアタックできる」(플레이어에, 048) · 「次にあなたがシグニによってダメージを受ける場合、代わりに…N枚トラッシュ」(SetTarget(e, 데미지 주는 카드), 010) · 「手札から＜天使＞のシグニを１枚捨てる」(가드 대신할 패 필터, 071) · 「その移動がバニッシュによるものでないなら」: 바니시 이동에는 묻지 않는다(056) |
| `EFFECT_REFRESH_LDECK` · `EFFECT_TREAT_RESONA` · `aux.IsResona(c, tp)` · `EVENT_EFFECT_PLAYED` · `Duel.GetStep()` · `Duel.ShuffleLife(p)` · `Duel.Awaken(c, true)` · 카드에 건 `EFFECT_DOUBLE_MINUS` 값 3·label 1 · SetCost `EFFECT_DAMAGE_SUBSTITUTE` + `SetTarget` · `GUARD_COST_ENA_ALT` + `SetEnaCost` | 「次に…行うリフレッシュは「…ルリグデッキからカード１枚をルリグトラッシュに置く。」になる」(플레이어에, `EFFECT_FLAG_NEXT_USE`면 한 번. 루리그 덱에서 고른다, WX25-P2-009) · 「あなたの効果１つによってこのシグニを参照する場合、レゾナとしても扱う」(SINGLE 표시) · 효과가 「レゾナ」를 볼 때(tp의 효과면 위 표시도, 052) · 「あなたの効果１つによって…シグニが合計１体以上場に出たとき」: 효과 하나가 끝날 때 그 효과로 장에 나온 시그니를 모아 한 번(eg, rp, 026 FAQ 1) · 어택 페이즈의 스텝(`STEP_SIGNI_ATTACK`·`STEP_LRIG_ATTACK`, 그 밖은 0. 「シグニアタックステップの間」 004) · 라이프 클로스를 섞는다(026) · 「ターン終了時まで、それを覚醒状態にする」(엔드 페이즈에 풀린다. 그 상태에서 그냥 覚醒하면 계속, 018·079) · 「代わりに３倍－される」(값 3), label 1이면 `SetOwnerPlayer`의 플레이어 효과만(「あなたの効果によって」 103) · 「シグニによってダメージを受ける場合、代わりに手札を１枚捨ててもよい」: 데미지를 주는 카드 필터(006) · 그 에나 카드로 가드할 때 추가로 낸다(「エナゾーンからカード１枚と《ガードアイコン》を持つカード１枚」 = 《無》, 007 FAQ 1) |
| 플레이어가 얻은 【起】 · `Duel.SelectPile(p, a, b)` · `EFFECT_DRAW_LIMIT` label `PHASE_DRAW` | 「このゲームの間、あなたは以下の能力を得る」의 【起】: `EFFECT_TYPE_IGNITION`을 `Duel.RegisterEffect(e, tp)`로 플레이어에(핸들러 없음, `SetCountLimit`은 그 능력 하나로 센다). 행동의 카드가 없고 프레임은 플레이어 칸을 눌러 쓴다. 출처 카드가 없어 【シャドウ（赤）】 등에 막히지 않는다(WX25-P2-003 FAQ 3). 처리 중 `e:GetHandler()`는 nil · 「どちらかの束を選び」: 두 묶음 장수를 보여 주고 0·1을 돌려준다(`WX_HINT_PILE`, 022) · 「ドローフェイズの間にカードを合計Ｎ枚までしか引けない」(드로 페이즈에 뽑은 것만 센다, TK05) |
| `EFFECT_CRUSH_SWAP` · `EFFECT_CRUSH_TO_TRASH` · `EFFECT_NO_REFRESH` · `EFFECT_ALL_NAMES` · `EVENT_EFFECT_TO_HAND` · `EFFECT_NO_BURST` + `SetTarget` · `EFFECT_CANNOT_LOSE` + `SetTarget` · 카드에 건 `EFFECT_NO_ATTACK_NEGATE` · `EFFECT_NO_PUT_NONHAND` 값 2 · `aux.PayExceed(tp, n)` · `aux.GainShinseitai(e, p)`·`ShinseitaiCount(p)`·`RemoveShinseitai(p, n)` | 「次に対戦相手のシグニによって…１枚がクラッシュされる場合、代わりに対戦相手のライフクロス１枚をクラッシュする」(플레이어에, SetTarget = 크러시하는 카드, 한 장마다·한 번. 상대 라이프가 없으면 그대로, WX25-P3-004) · 「次にアタックによって…一番上のカードが…代わりにトラッシュ」(라이프의 주인에, 라이프 버스트 없음, 【ランサー】는 아니다, 032) · 「リフレッシュできない」(덱 0장으로 계속, 028) · 「場にあるこのルリグはすべてのルリグのカード名を得る」(037) · 효과 하나로 패에 온 카드 묶음(eg, rp, 023) · 크러시된 카드를 발동할 때 보는 라이프 버스트 금지(003 FAQ 3) · 「…からのダメージによってゲームに敗北しない」(데미지를 주는 카드 필터, 049) · 「このシグニのアタックは対戦相手の効果によって無効にならない」(057) · 「自分の、シグニとスペルの効果によってシグニを新たに場に出せない」(009) · 처리 중의 「エクシードＮを支払ってもよい」(냈으면 true) · 【みこみこ親衛隊】 얻기·개수·없애기 |
| `EVENT_EFFECT_TO_ENA` · `Duel.GetEnaPlacedThisTurn(p, by_cost_effect, from)` | 「あなたの効果１つによってあなたのエナゾーンにカードが合計１枚以上置かれたとき」(효과 하나가 끝날 때 한 번, eg = 에나에 간 카드, rp. 코스트로 놓인 것은 빼고, SPDi43-13) · 셋째 인자 = 놓이기 전 위치(「デッキから…エナゾーンに移動していた」, 놓일 때 기록, WXDi-P02-074). API 3.37 |
| `aux.EVENT_KEYWORD_GAINED + code` · `c:GetCheckOrder()` · `Duel.Crush`의 크러시한 카드 | 「…を得たとき」: 코어가 룰 처리마다 장의 시그니가 【アサシン】·【ランサー】·【ダブルクラッシュ】를 얻은 수(자기 인쇄 능력 빼고)를 비교해 늘면 그만큼(`aux.GrantKeyword`·【常】·【常】 아래로 나오기 모두. 용어집: 能力を新たに得られない, WXDi-P04-035) · 이 턴에 크러시로 체크 존에 놓인 몇 번째 라이프 클로스인가(아니면 0, WXDi-P12-036) · 효과로 크러시하면 그 효과의 카드가 장 밖이어도 `Duel.GetCrusher()`(시그니의 라이프 버스트도 「シグニによって」, WXDi-P12-030 FAQ 1). API 3.37 |
| `Duel.GainBond(p, {cid, ...})` · `Duel.GetBonds(p)` · `aux.GainBond(tp)` · `aux.HasBond(c, p)` · `aux.BondCon(f)` · `aux.BOND_NAMES` · `REASON_ATTACK` · `Duel.Reface(c)` · `Duel.GetCrushLog(p)` · `EFFECT_DOUBLE_MINUS` label 2·겹침 · `EFFECT_MUST_TARGET` 값 1 · 데미지를 막을 것 고르기 | 【絆】(API 3.24, 용어집: 絆): 「好きな生徒１人との絆を獲得する」 = `aux.GainBond(tp)`(후보 `aux.BOND_NAMES` = 【絆】 능력이 있는 생도 카드명, 프레임은 `WX_HINT_BOND` 창. 공개, 잃지 않는다, 같은 이름은 한 번) · 얻은 카드명 cid 표 · 그 카드가 p가 絆을 얻은 카드명인가 · 【絆常】【絆自】【絆起】【絆出】의 `SetCondition(aux.BondCon(f))`(핸들러의 컨트롤러가 그 카드명의 絆을 가졌을 때만. 【絆出】은 장에 나올 때 본다, WX25-CP1 룰 가이드) · `EVENT_CRUSHED`의 r: 어택 자체의 데미지로 크러시했다(【ランサー】·효과 데미지는 아니다, WX25-CP1-012 FAQ 2) · 「このシグニを裏向きにし、表向きにする」: 그 자리에서 새 객체(받던 효과·수정이 없어진다, 【出】 없음, 붙은 카드는 룰 처리로 트래시. 060 FAQ 2) · 이 턴에 크러시된 p의 라이프마다 크러시한 카드의 그때 정보 `{card, controller, type, color, classes, all_class}`(「このターンに…青の＜ブルアカ＞のシグニがクラッシュした…１枚につき」 042) · 출처 시그니에 건 label 2 = 「それの効果によって対戦相手のシグニのパワーが－される場合、代わりに２倍」(089, 나중 효과도 그 시그니의 것 FAQ 1). 따로 걸린 2배는 곱한다(070 FAQ 1) · 값 1이면 「能力か効果で…可能ならばこのシグニを対象とする」(시그니가 아닌 출처도, 060·WXDi-P11-040. 값이 없으면 시그니의 능력·효과만) · 「次に…ダメージを受けない」·횟수 제한·【シグニバリア】【ルリグバリア】가 둘 이상 맞으면 데미지를 받는 플레이어가 고른다(006 FAQ 3, 계속되는 것이 맞으면 그것) |
| `EFFECT_IGNITION_COST_DOWN` · `Duel.GetEnaPlacedThisTurn(p, true)` | 「次にあなたが使用するルリグの【起】能力の使用コストは《無》減る」(플레이어에 FIELD `(1,0)`, `SetEnaCost` = 뺄 기호, `SetTarget`이 없으면 루리그의 【起】, `EFFECT_FLAG_NEXT_USE`면 그 【起】를 쓰면 사라진다. 줄일 기호가 없어도, WX25-CD1-17 FAQ 1) · 둘째가 true면 이 턴에 코스트·효과로 p의 에나 존에 놓인 카드만(「このターンにコストか効果によって…置かれていた」 13. 에나 페이즈·크러시는 룰) |
| `EFFECT_REDIRECT_ATTACK` · `EFFECT_LEAVE_GUARD` label 2 · `Duel.GainBond(p, cid)` · `Duel.GetUsedCards(p, true)` · `Duel.GetDiscardedThisTurn(p)` · `Duel.GetDeckTrashedThisTurn(p)` | API 3.27(WXDi-CP02): 「対戦相手のシグニが正面にアタックする場合、代わりにこのシグニのあるシグニゾーンにアタックする」(SINGLE, `LOCATION_SZONE`. 시그니 존 어택이므로 【アサシン】은 무시·어택 시 떠나도 대미지 없음, ペロロ人形 FAQ 2/4/5) · 배틀로 장을 떠날 때도 대체(`SetOperation` 호출 + `banish(stay=true)`로 바니시는 성립 → 【ランサー】 발동, ペロロ人形 FAQ 5) · 후보 표 대신 정수 cid를 주면 묻지 않고 바로 【絆】 획득(連邦生徒会) · 둘째가 true면 이 게임 중 p가 쓴 아츠·스펠·피스(「このゲームの間、あなたが…ピースを使用していない」 WXDi-CP02-001~004) · 이 턴에 p가 패에서 버린 카드 / 덱에서 트래시에 놓인 카드 묶음(지금 어디 있든, WXDi-CP02-055·078·087) |
| `GUARD_COST_SIGNI_ALT` · `GUARD_COST_LOSE_ABILITY` · `EFFECT_DAMAGE_SUBSTITUTE` + `EFFECT_FLAG_REPLACE_FORCED` · `Duel.GetOppEffectLifeLeftCount(p)` · `Duel.CanGrowAssistToMain`·`GrowAssistToMain` · `EFFECT_NO_SELF_DOWN_COST` · `EFFECT_NO_BURST` + `EFFECT_FLAG_NEXT_USE`(시그니에) | API 3.28(WX26-P1): 「【ガード】する際、《ガードアイコン》を持つカードを１枚捨てる代わりにこのシグニを場からトラッシュに置いてもよい」(시그니에 SINGLE, WX26-P1-073) · 「代わりにこの能力を失ってもよい」(플레이어에 FIELD, WX26-P1-002 リコレクト) · `SetCost`가 있는 `EFFECT_DAMAGE_SUBSTITUTE`에 `EFFECT_FLAG_REPLACE_FORCED`면 강제 대체(`SetLabel(n)`으로 n회분, 못 버려도 1회 차감, WX26-P1-006 FAQ 2·3) · 이 턴에 상대 효과로 다른 영역으로 이동한 p의 라이프 클로스 장수(대미지 크러시 제외, WX26-P1-048 FAQ 1) · 어시스트 존의 루리그 위에 일반 루리그로 그로우(어시스트 존에 있는 동안 `TYPE_ASSIST_LRIG` 취급) + 【起】 코스트 자신 다운 금지(WX26-P1-049) · 시그니에 건 `EFFECT_NO_BURST` + `EFFECT_FLAG_NEXT_USE`는 다음 어택 크러시 맨 위 1장만 버스트 발동 금지(더블크래시 2장째는 발동, WX26-P1-083 FAQ 1) |
| `EFFECT_NO_DAMAGE_REPLACE` · `EFFECT_ASSIST_GROW_UNDER` · `EFFECT_TREAT_SIGNI` · `EFFECT_LOSE_ABILITY` value 1 | API 3.29(WX26-P2): 「このシグニが対戦相手にダメージを与える場合、そのダメージは置き換えられない」(시그니에 SINGLE, `prevent_damage`·배리어·`EFFECT_DAMAGE_SUBSTITUTE` 무시, WX26-P2-058) · 「アシストルリグのグロウコストを支払う際、《無×1》を支払う代わりにあなたのルリグの下からカード１枚をルリグトラッシュに置いてもよい」(플레이어에 FIELD, WX26-P2-049) · 「あなたの効果１つによってこのカードを参照する場合、シグニとして扱ってもよい」(SINGLE, `c:IsSigni()`가 참, WX26-P2-084) · `EFFECT_LOSE_ABILITY`에 `SetValue(1)`을 주면 이 효과를 등록한 능력(`made_by`) 이외의 능력만 상실(WX26-P2-001 FAQ 2·3) |
| `aux.CallLiver(tp, n)` · `aux.LiverCount(tp)` · `aux.Collab(tp, n)` · `aux.CollabCost(n, ena)` · `GUARD_COST_SCRIPT` · `EFFECT_CRUSH_SUBSTITUTE` label 1 | API 3.35(WXDi-CP01): 「コラボライバーＮ人を呼ぶ」= ライバートークン N개(플레이어 개수, `Duel.GainBarrier(p, 2, n)`·`GetBarrier(p, 2)`, 프레임 플레이어 칸에 표시) · 「コラボライバー１人とコラボする」= 1개를 쓴다(처리 중이면 `aux.Collab`, 【起】 코스트면 `aux.CollabCost(1, "{C}")`) · 「《ガードアイコン》を持つカードを１枚捨てる代わりに…してもよい」의 「…」를 `SetCost`로(플레이어에 FIELD, chk 0 = 낼 수 있는가. 가드 추가 《無》도 낸다, 【ガード】한 것이라 「【ガード】したとき」도 발동. WXDi-CP01-005 FAQ 2·3) · 「ライフクロス１枚が…クラッシュされる場合、代わりに…」: `SetLabel(1)`이면 크러시할 장마다 따로 대신하고, 몇 장을 대신할지 먼저 다 정한 뒤 낸다. `SetCost`의 `ev` = 이미 대신하기로 한 장수(WXDi-CP01-023 FAQ 1·2) |
| `aux.AddSong(c, op)` · `aux.HasSong(c)` · `aux.UseSong(e, tp, code)` · `aux.AddSongIgnition(c, desc)` | WX26-CP1 【歌のカケラ】: 시그니의 【歌のカケラ】 능력은 그 자체로는 아무것도 하지 않는다. 시그니 스크립트가 `aux.AddSong(c, function(e, tp) … end)`로 처리 함수를 등록하고, 루리그의 「【起】《ターン１回》エナゾーンから【歌のカケラ】を持つカード１枚をトラッシュに置く：このルリグはそのカードの【歌のカケラ】を使用する。」는 `aux.AddSongIgnition`. 처리 함수는 쓰는 루리그의 효과 e로 불린다(루리그의 효과라 【シャドウ（ルリグ）】는 대상으로 못 한다, 세트 룰 가이드). 덱의 카드는 대전 시작 때 스크립트를 읽으니 표가 찬다 |
| `Duel.CanPutInstead(y, x)` | 「…と場所を入れ替える」: 장의 x가 떠나고 y가 그 존에 새로 나올 수 있는가(레벨·리미트(x 제외)·【ライズ】는 불가·배치 금지). 되면 x를 옮긴 뒤 `Duel.PutOnField(y, p, true, false, true, zone)` |
| 스펠/クラフト(TYPE_SPELL + TYPE_CRAFT) | 메인 페이즈에 루리그 덱에서 쓴다(WXDi-P14-TK01~05). 쓴 뒤 트래시 대신 제외는 クラフト 룰. `Duel.AddCraft(cid, tp)`로 루리그 덱에 |
| `Duel.SetSelectCheck(f)` | 0장도 검증한다: 0장을 포함해 통과하는 조합이 없으면 묻지 않고 빈 선택(「レベルの合計が…と同じになるように好きな数」 WXDi-P14-027 FAQ 1) |
| `Duel.GetCutinSpell([tp])` `Duel.NegateSpell()` `c:GetCostTotal()` | 스펠 컷인 중인 스펠·피스(tp를 주면 체인 맨 위까지 보고 tp가 아닌 쪽의 것, 컷인 창의 조건에서도) / 그 효과를 打ち消す / 적힌 코스트 합계 |
| `Duel.AnnounceCard(p)` `c:IsCardName(cid)` | 카드명 선언 / 그 이름인가 |
| `Duel.GetAttackDrawCount(p)` | 이 턴의 어택 페이즈에 뽑은 장수 |
| `aux.AddRide(c, desc)` `Duel.Ride(c)` `c:IsDrive()` | 【ライド】 / 센터 루리그가 c에 탄다(턴 종료 시까지, 갈아탄다) / ドライブ状態. 그렇게 되면 `EVENT_DRIVE` |
| `Duel.PutKey(c, p)` | 효과로 키를 장에(코스트 없이). 「アーツ·スペルを使用したとき」는 `EVENT_USE_CARD`(eg = 그 카드, ep) |
| `Duel.NegateAttack()` | 「そのアタックを無効にする」. 가드에 추가로 버리게 하는 것은 `EFFECT_GUARD_COST`(`GUARD_COST_ICON`)(플레이어에, 값 = 장수) |
| `Duel.GetDeckbottomGroup(p, n)` | 덱 아래 n장(맨 아래가 첫째) |
| `aux.AddAcce(c, desc, cost)` | 《アクセアイコン》와 에나 존에서 붙이는 【起】. cost가 없으면 《緑×0》 |
| `aux.AddRise(c, filter, count, check, from)` | 라이즈 조건 「あなたの…のシグニＮ体の上に置く」(`EFFECT_RISE` 키워드 효과. value = count, `SetCheck` = check). filter는 소재 하나, check(g)는 소재 전체(「レベルの異なる」면 `aux.DistinctLevels`). 2체 이상이면 낼 존을 고른 뒤 나머지 소재를 고르고(손에서 낼 때·`Duel.PutOnField` 모두), 모두 한 존에 겹친다. from이면 나머지 소재를 그 위치에서(「トラッシュにある…３枚を重ね」면 `LOCATION_TRASH`. 트래시에서 깐 카드는 트리거하지 않는다, WXEX1-35) |
| `aux.AddCross(c, cid, side)` | 크로스 조건 「《X》の右／左」(`EFFECT_CROSS` 등록). side는 `CROSS_RIGHT`/`CROSS_LEFT`, 여러 번 부르면 「か」 |
| `aux.AddResonaProc(c, n, filter, loc, timing, min, check)` | 장수가 여러 가지면 min~n장과 조합 검증 `check(g)`(`e:SetCheck`). 【出】의 `ev` = 출현 조건으로 트래시한 시그니의 레벨 합계. 레조나 출현 조건: loc의 filter 시그니 n체를 트래시. timing은 `TIMING_MAIN`/`TIMING_ATTACK`. `EFFECT_RESONA`를 등록 |
| `aux.NonResonaClass(race)` | 「レゾナでない＜X＞のシグニ」 필터 |
| `aux.LifeBurst(id)` | 효과 설명 번호: 라이프 버스트 문장 |
| `aux.DreamColors(tp)` | 「【ドリームチーム】合計Ｎ種類以上の色を持つ」: 내 루리그 3체가 가진 색의 종류 수(무색은 세지 않는다) |
| `aux.GameCenterGrant(e, tp, g)` | 「このゲームの間、あなたのセンタールリグは以下の能力を得る」: 원형 g를 센터 루리그에 준다(그로우해도 새 센터가 얻는다) |

## Group

`Group.CreateGroup(...)` `g:GetCount()` `g:GetFirst()` `g:IsContains(c)` `g:AddCard(c)` `g:Filter(f, ex, ...)` `for c in g:Iter() do … end`

## 상수

모든 상수는 `script/constant.lua`(유프로 constant.lua)에 있다. 코어가 카드 스크립트보다 먼저 읽는다. 엔진 블록은 `wx_runner --write-constants`, 클래스 블록(`SYS_*`·`RACE_*`·`LRIG_*`·`SET_*`)은 `tools/build_db.py`가 다시 쓴다. 새 엔진 상수는 core/src/script.cpp의 `kConstants`에 넣고 `--write-constants`를 돌린다.

### 합친 효과 코드(API 3.12)

한 가지 경우만 받던 코드를 범위(SINGLE / FIELD 카드 / FIELD 플레이어)와 값으로 고르는 코드로 합쳤다. 예전 이름은 없다.
플레이어에 건다 = FIELD `SetTargetRange(1,0)`·`(0,1)`(대상 필터 없음), 카드에 건다 = SINGLE 또는 FIELD에 위치 범위·`SetTarget`.

| 예전 | 지금 |
|---|---|
| `BANISH_TO_TRASH` `ZERO_TO_TRASH` `KILL_TO_TRASH` `LEAVE_TO_LTRASH` `LEAVE_EXCLUDE` `RESONA_TO_LTRASH` `CHECK_TO_TRASH` | `EFFECT_MOVE_REDIRECT` + `SetValue(aux.REDIRECT.<같은 이름>)`. 효과로 주면 `aux.GrantRedirect(e, tc, fn)`. `KILL_TO_TRASH`는 이 카드에 FIELD `(0,LOCATION_SZONE)` |
| `CANNOT_BANISH` `NO_BOUNCE` `NO_SELF_TRASH` `BANISH_ONCE` | `EFFECT_NO_MOVE` + `SetValue(NOMOVE_BANISH / NOMOVE_BOUNCE / NOMOVE_SELF_TRASH)`, 「次に」는 `EFFECT_FLAG_NEXT_USE`. 효과로 주면 `aux.GrantNoMove(e, tc, kind)`, 확인은 `c:HasNoMove(kind)` |
| `SKIP_GROW` `SKIP_ENA` `SKIP_MAIN` `SKIP_ATTACK_PHASE` `SKIP_SIGNI_ATTACK` `SKIP_LRIG_ATTACK` | `EFFECT_SKIP_PHASE` + `SetValue(PHASE_* / STEP_SIGNI_ATTACK / STEP_LRIG_ATTACK)`(합칠 수 있다) |
| `PREVENT_DAMAGE`(값 2·3) `NO_LRIG_DAMAGE`(값 1) `NO_DAMAGE`(값 1·2) | `EFFECT_NO_DAMAGE` + `SetValue(aux.DAMAGE.*)`, 「次に」는 `EFFECT_FLAG_NEXT_USE`, 「…のシグニによって」는 `SetTarget` |
| `ATTACK_ONCE` `SIGNI_ATTACK_ONCE`(값 1) | `EFFECT_ATTACK_COUNT` 값 1(카드에 = 그 카드, 플레이어에 = 시그니 어택 스텝 합계, `SetLabel(1)` = 턴 전체) |
| `GUARD_ENA` `GUARD_EXTRA` `GUARD_TAX` `GUARD_BY_THREE` | `EFFECT_GUARD_COST` + `SetLabel(GUARD_COST_ENA / ICON / TAX / BY_THREE)` |
| `NO_GUARD` · `CANNOT_GUARD`(값 = 레벨) · `LOSE_GUARD` | `EFFECT_CANNOT_GUARD`(`SetTarget` 없음 = 가드 자체 금지, 있으면 그 카드로만 금지) · `EFFECT_GUARD_ICON` 값 -1 |
| `NO_OPP_POWER_CARD` · `INVERT_PLUS` `INVERT_MINUS` | `EFFECT_NO_OPP_POWER`(카드에) · `EFFECT_INVERT_POWER` + `SetValue(POWER_INVERT_PLUS / POWER_INVERT_MINUS)` |
| `LTRASH_IGNITION` `UNDER_IGNITION` `UNDER_ABILITY` | `EFFECT_GAIN_ABILITIES`(`SetTargetRange(LOCATION_LTRASH,0)`면 루리그 트래시, `SetTarget` = 「ルリグの」 등) |
| `PAY_SUBSTITUTE` | `EFFECT_ADD_PAY_COLOR` FIELD `(LOCATION_ENA,0)` + `SetTarget` |
| `NO_BURST_CRUSH` `NEXT_CRUSH_NO_BURST` · `Duel.SetBurstTax` `Duel.SetBurstVeto` | `EFFECT_NO_BURST`(크러시하는 카드에 / 플레이어에 + `EFFECT_FLAG_NEXT_USE`) · `Duel.SetBurstCost(c, cost, 내는 플레이어)` |

- 지속 효과 코드: `EFFECT_SET_POWER` `EFFECT_UPDATE_POWER` `EFFECT_CHANGE_COLOR` `EFFECT_ADD_COLOR` `EFFECT_ADD_CLASS` `EFFECT_CHANGE_LEVEL` `EFFECT_UPDATE_LEVEL` `EFFECT_UPDATE_LIMIT` `EFFECT_LOSE_ABILITY` `EFFECT_COPY` `EFFECT_MULTI_ENA`
- 부여: `EFFECT_GRANT`
- 금지·상한: `EFFECT_CANNOT_ATTACK`, `EFFECT_UPDATE_HAND_LIMIT`(FIELD, `SetTargetRange(1,0)` 자기 / `(0,1)` 상대, 값 ±), `EFFECT_SKIP_PHASE`(`PHASE_GROW`)(「グロウフェイズをスキップする」, FIELD를 플레이어에), `EFFECT_CANNOT_GUARD`(FIELD를 플레이어에. `SetTarget(e, c)` = 가드에 못 쓰는 카드(예: `x:IsSigni() and x:GetLevel()==1`), `SetTarget`이 없으면 가드 자체를 못 한다), `EFFECT_NO_MOVE`(`NOMOVE_BANISH`)(「バニッシュされない」: 효과·배틀·파워 0 이하 룰 처리 모두. 바니시가 아닌 이동은 막지 않는다), `EFFECT_NO_DAMAGE` + `EFFECT_FLAG_NEXT_USE`(「次にダメージを受ける場合、代わりにダメージを受けない」: FIELD를 플레이어에, 한 번 쓰면 사라진다. `SetOperation`이 있으면 막았을 때 부른다), `EFFECT_CANNOT_CRUSH`(「ライフクロスはクラッシュされない」: FIELD를 플레이어에. 어택·효과 모두), `EFFECT_MUST_ATTACK`(「可能ならばアタックしなければならない」: 이걸 가진 시그니가 어택할 수 있는 동안 시그니 어택 스텝을 끝낼 수 없다), `EFFECT_MUST_FRONT`(「対戦相手がシグニを配置する場合、可能ならばこのシグニの正面に」: SINGLE. 메인 페이즈·효과로 놓기 모두), `EFFECT_FREE_IGNITION`(「【起】能力を…コストを支払わずに使用できる」: SINGLE을 카드에. 그 카드의 【起】을 한 번 에나·코스트 없이 쓰고 사라진다. 코인은 낸다), `EFFECT_SET_BASE_POWER`(「基本パワーは…になる」: SET_POWER·UPDATE_POWER보다 먼저), `EFFECT_RESONA`(출현 조건. 값 = 재료 수. `aux.AddResonaProc`로 만든다), `EFFECT_CROSS`(크로스 조건. SINGLE, 값 = 짝의 cid(동명이 갈리면 대표 cid), label = `CROSS_RIGHT`「《X》の右」/ `CROSS_LEFT`「《X》の左」. 여러 개 등록하면 「か」. 3체 크로스의 「かつ」는 아직), `EFFECT_IMMUNE`(「…の効果を受けない」. 값 = `(e, 출처 카드, 출처 플레이어)` → bool. 파워·텍스트 변경, 이동, 상태 변경을 막는다. 이동·바니시 함수의 반환값으로 됐는지 안다), `EFFECT_SHADOW`(【シャドウ】「対戦相手によって対象にされない」. 값이 없으면 상대의 모든 대상 지정을 막고, 값 = `(e, 출처 카드, 출처 플레이어, 라이프 버스트인가)` → bool이면 「【シャドウ（…）】」로 맞는 출처만 막는다. 예: 【シャドウ（スペル）】 = `SetValue(function(e,x) return x:IsType(TYPE_SPELL) end)`), `EFFECT_MOVE_REDIRECT` + `aux.REDIRECT.BANISH_TO_TRASH`(바니시되면 에나 대신 트래시. 플레이어에 등록하면 「このターン」), `EFFECT_SKIP_PHASE`(`PHASE_ENA`)(FIELD, `SetTargetRange(0,1)` = 상대), `EFFECT_ATTACK_COUNT` 값 1, `EFFECT_GUARD_ICON`(패의 시그니가 《ガードアイコン》を持つ), `EFFECT_GROW_PROC`(루리그에 SINGLE: `SetCost` = 【グロウ】 조건, `SetMinCost`·`SetDeclare`+`Duel.SetUseCost` = 그로우 코스트 감소). `EFFECT_CANNOT_CRUSH`의 값이 `CRUSH_NON_DAMAGE`면 데미지 외의 크러시만 막는다. `EFFECT_CANNOT_GUARD`(`SetTarget` 없음)(FIELD, `(0,1)` = 상대가 가드할 수 없다), `EFFECT_GRANT_LIFEBURST`(FIELD, `(1,0)` = 자기의 모든 영역에서 LB 없는 카드가 `SetLabelObject`의 LB를 얻는다. `SetTarget`이 있으면 그 카드만), `EFFECT_REDUCE_COST`(다른 카드의 사용 코스트를 줄인다: FIELD, `(1,0)`, `SetTarget(function(e,c))` = 어느 카드, `SetEnaCost("{C}")` = 빼는 기호, `SetValue` = 몇 번. 늘어난 코스트가 아니라 인쇄된 코스트에서 뺀다. 자기 코스트를 정하는 카드는 이 결과를 base로 받는다. 「次に…を使用する場合」는 `SetProperty(EFFECT_FLAG_NEXT_USE)`), `EFFECT_CANNOT_PLAY`(SINGLE: 조건이 맞는 동안 이 시그니를 새로 장에 낼 수 없다. 효과로도), `EFFECT_CANNOT_USE_ARTS`(FIELD, `(1,0)` = 자기는 아츠를 쓸 수 없다), `EFFECT_DISABLE_ABILITY`(그 분류의 능력을 쓸 수 없다·발동하지 않는다·적용되지 않는다. 값 = `ABILITY_*` 비트. 예: 「【出】能力は発動しない」 = `ABILITY_ON_PLAY`). `EVENT_BANISHED`의 `ev` = 바니시되기 직전의 레벨
- 옆 존까지 어택: `EFFECT_ATTACK_NEIGHBOR`(SINGLE. 어택할 때 묻는다)
- 키워드: `EFFECT_LANCER` `EFFECT_S_LANCER` `EFFECT_DOUBLE_CRUSH` `EFFECT_TRIPLE_CRUSH` `EFFECT_ASSASSIN` `EFFECT_SHOOT` (인쇄는 `SINGLE` + `SetRange(LOCATION_SZONE)`, 부여는 `c:GrantEffect`)
- 이벤트: `EVENT_ON_PLAY` `EVENT_LEAVE_FIELD` `EVENT_BANISHED` `EVENT_TO_TRASH` `EVENT_TO_ENA` `EVENT_TO_HAND` `EVENT_DRAW` `EVENT_ATTACK` `EVENT_CRUSHED` `EVENT_DAMAGE` `EVENT_GROW` `EVENT_REFRESH` `EVENT_TURN_END` `EVENT_MOVED_TO_DECK`(효과 하나에 한 번, eg = 옮겨진 카드, rp = 효과의 플레이어) `EVENT_VIRUS_REMOVED`(【ウィルス】 하나마다, ep = 그 존의 주인, ev = 존 번호) `EVENT_BLOOD_ARMED`(血晶武装状態가 됐을 때만, eg = 그 시그니, ep = 컨트롤러) `EVENT_REVEALED_FROM_HAND`(효과로 패를 공개, 공개 한 번에 한 번. eg = 공개한 카드, ep = 패 주인, rp = 효과의 플레이어. 패의 카드 자신의 【自】는 `SetRange(LOCATION_HAND)`) `EVENT_LIFE_ADDED`(라이프 클로스에 1장 더해질 때마다, ep = 그 라이프의 주인) `EVENT_LIFEBURST`(라이프 버스트를 발동했다, ep = 주인) `EVENT_RISEN`(이 시그니가 라이즈됐다. eg = 밑이 된 시그니, `Duel.GetRiser()` = 위에 놓인 시그니) `EVENT_HEAVEN`(《ヘブン》した. eg = 크로스한 시그니 전부, ep = 컨트롤러. 「このシグニが《ヘブン》したとき」는 SINGLE) `EVENT_PHASE_START+PHASE_*`(코어가 내는 것은 UP(업한 뒤, 「ターン開始時」)·ENA·GROW·MAIN·ATTACK뿐. 「ターン終了時」는 `EVENT_TURN_END`) `EVENT_CUSTOM`
- 이유: `REASON_RULE` `REASON_EFFECT` `REASON_BATTLE` `REASON_COST` `REASON_DISCARD` `REASON_DAMAGE` `REASON_RESONA`(레조나 출현 조건) `REASON_BANISH`(바니시로 옮겨짐)
- 위치: `LOCATION_MDECK` `LOCATION_LIFE` `LOCATION_LDECK` `LOCATION_HAND` `LOCATION_TRASH` `LOCATION_LTRASH` `LOCATION_ENA` `LOCATION_CHECK` `LOCATION_EXCLUDE` `LOCATION_LRIG` `LOCATION_ASSIST` `LOCATION_KEY` `LOCATION_SIGNI` `LOCATION_CHEER` `LOCATION_SZONE` `LOCATION_FIELD`
- 클래스·루리그 타입: `SYS_*`(系統, 콜론 없는 클래스 포함) `RACE_*`(種族) `LRIG_*`. `script/constant.lua`의 클래스 블록(목록: `tools/classes.json`, 이름은 `lang/<언어>/strings.conf`)
- 그 외: `TYPE_*` `COLOR_*` `TIMING_MAIN` `TIMING_ATTACK` `TIMING_CUTIN` `PHASE_*` `RESET_PHASE`
- `math.random`은 코어 PRNG다(결정론).
