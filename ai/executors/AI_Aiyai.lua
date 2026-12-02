-- AI_Aiyai(아이야이 AI, 올스타) executor. 운영(사용자, 2026-12-03):
--   어그로. 緑弐ノ遊 スイングライド(스윙라이드)로 한 턴에 라이프를 4~5장까지 크러시.
--   ハッカドール１号·２号와 カルタ로 어드밴티지를 얻어 스윙라이드를 계속 꺼낸다.
--   5레벨이 되면 루리그 본체 능력과 フラコスタ의 완전 내성 부여로 킬각을 잡는다.
-- 규칙은 가산점(s:prefer). 이름 붙은 가산점(x.<이름>)은 학습이 고친다

local SWINGRIDE = 2599    -- 緑弐ノ遊 スイングライド(레조나)
local FURACOSTA = 6061    -- 緑伍ノ遊 フラコスタ(레조나)
local ROYAL = 3235        -- アイヤイ★ロイヤルフラッシュ(레벨 5)
local HACKER1, HACKER2 = 3126, 3128
local KARUTA = 1505       -- 壱ノ遊 カルタ(효과로 나오면 1장 드로)
-- 레조나 재료로 먼저 쓸 것(ウォスラ는 트래시에 가면 에나로 간다)과 아낄 것
local CHEAP = {[2691] = 10, [1503] = 6, [1357] = 6, [1355] = 4}
local MIYAKOKESHI = 1503  -- 異血之遊 †ミヤコケシ†(【起】《ダウン》: 덱 위가 유구면 패에)
-- 이 덱의 유구 시그니(해커돌이 패에서 낼 수 있는지 볼 때). 서번트 제외 전부
local YUGU = {[1357] = true, [1503] = true, [1505] = true, [3126] = true, [1355] = true, [3128] = true, [2560] = true,
              [2691] = true, [6183] = true, [6106] = true, [6158] = true, [3245] = true}
local WHITE, RED = 1, 2

-- 패에서 해커돌(1호는 흰색이 아닌, 2호는 빨간색이 아닌 레벨 3 이하 유구)이 낼 수 있는 카드인가
local function hacker_can(s, doll, cid)
  local c = s:card(cid)
  if not (c and YUGU[cid] and cid ~= HACKER1 and cid ~= HACKER2 and c.level <= 3) then return false end
  if doll == HACKER1 then return (c.color & WHITE) == 0 end
  return (c.color & RED) == 0
end
local KEEP = {[3245] = true, [6158] = true, [HACKER1] = true, [HACKER2] = true}

function on_request(r, s)
  if r.hint == HINT_MAIN then
    -- 해커돌을 먼저 낸다: 【出】로 패의 유구를 내면 1장 드로(사용자 관전: ピンボール을 그냥 내고 해커돌을 냈다)
    local hand = s:cids(ME, "hand")
    local doll_target = {}
    for _, doll in ipairs({HACKER1, HACKER2}) do
      if s:option(ACT_PLAY, doll) then
        for _, cid in ipairs(hand) do
          if hacker_can(s, doll, cid) then doll_target[cid] = true end
        end
      end
    end
    for i, o in ipairs(r.options) do
      if o.kind == ACT_PLAY and (o.cid == HACKER1 or o.cid == HACKER2) and next(doll_target) then s:prefer(i, "aiyai.hacker_first", 15) end
      if o.kind == ACT_PLAY and doll_target[o.cid] then s:prefer(i, "aiyai.hold_for_hacker", -10) end
      -- 미야코케시 능력(다운)을 먼저 쓰고 레조나 재료로(업 상태로 먹지 않게). 레조나(기본 25 + 60)보다 크게
      if o.kind == ACT_ABILITY and o.cid == MIYAKOKESHI and s:option(ACT_RESONA, SWINGRIDE) then s:prefer(i, "aiyai.miyakokeshi_before_resona", 90) end
      -- 미야코케시는 정면이 비어도 어택보다 능력(유구를 패에)이 낫다: 범용 감점(down_ability_open_lane)을 덮는다.
      -- 범용 감점만 켜면 아이야이 미러 46.1%(2026-12-03)
      if o.kind == ACT_ABILITY and o.cid == MIYAKOKESHI then s:prefer(i, "aiyai.miyakokeshi_dig", 6) end
      if o.kind == ACT_RESONA and o.cid == SWINGRIDE then s:prefer(i, "aiyai.swingride", 60) end
      if o.kind == ACT_ABILITY and o.cid == FURACOSTA then s:prefer(i, "aiyai.furacosta_remove", 30) end
      -- 추가 어택 페이즈: 상대 라이프가 적으면 킬각
      if o.kind == ACT_ABILITY and o.cid == ROYAL and s:life(OPP) <= param("aiyai.royal_life", 3) then
        s:prefer(i, "aiyai.royal_extra_attack", 40)
      end
    end
    return
  end
  if r.hint == HINT_PRE_ATTACK then
    -- フラコスタ: 유구 시그니 1체에 「対戦相手の効果を受けない」
    for i, o in ipairs(r.options) do
      if o.kind == ACT_ABILITY and o.cid == FURACOSTA then s:prefer(i, "aiyai.furacosta_shield", 25) end
    end
    return
  end
  if r.type ~= REQ_CARDS then return end
  -- 해커돌 【出】: 패에서 낼 유구 시그니는 카루타(효과로 나오면 드로)
  if r.source == HACKER1 or r.source == HACKER2 then
    for i, o in ipairs(r.options) do
      if o.cid == KARUTA then s:prefer(i, "aiyai.hacker_karuta", 20) end
    end
    return
  end
  -- 레조나 재료: 싼 것부터, 핵심 카드는 아낀다
  if r.source == SWINGRIDE or r.source == FURACOSTA then
    for i, o in ipairs(r.options) do
      if o.down then s:prefer(i, "aiyai.resona_down_first", 8) end  -- 이미 다운(능력을 쓴) 시그니부터
      if CHEAP[o.cid] then s:prefer(i, "aiyai.resona_cheap", CHEAP[o.cid]) end
      if KEEP[o.cid] then s:prefer(i, "aiyai.resona_keep", -20) end
    end
  end
end
