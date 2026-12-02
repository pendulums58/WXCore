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
local KEEP = {[3245] = true, [6158] = true, [HACKER1] = true, [HACKER2] = true}

function on_request(r, s)
  if r.hint == HINT_MAIN then
    for i, o in ipairs(r.options) do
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
      if CHEAP[o.cid] then s:prefer(i, "aiyai.resona_cheap", CHEAP[o.cid]) end
      if KEEP[o.cid] then s:prefer(i, "aiyai.resona_keep", -20) end
    end
  end
end
