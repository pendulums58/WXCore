-- AI_Tama(타마 AI, 올스타) executor. 운영(사용자, 2026-12-03):
--   1턴에 코인을 얻어 月鍵の巫女(월건 키)를 연다. 같은 레벨 시그니 서치는 1턴에 2면(리미트 2)을 채울 레벨 1 두 장 확보용.
--   월건을 트래시에 보내는 추가 서치는 유연하게. 월건이 떨어진 뒤 코인이 생기면 劫末の唄鍵 ワールド・エンド(월드엔드 키).
--   극순 아크이기스·아이아스·치타이쿠로 면을 잡고, 암·웨폰의 업 능력으로 祝輪の巫女(축륜 타마)가 연속 공격.
-- 규칙은 가산점(s:prefer). 이름 붙은 가산점(x.<이름>)은 학습이 고친다
-- 카드 점수표가 켜진 뒤 효과가 없는 규칙(gekken_key·gekken_level1·gekken_not_guard·haniel_full_field·keep_wall)은 뺐다(A5h, 2026-12-03)

local GEKKEN = 1448      -- 月鍵の巫女 タマヨリヒメ(키)
local WORLD_END = 6980   -- 劫末の唄鍵 ワールド・エンド(키)
local SHUKURIN = 6114    -- 祝輪の巫女 タマヨリヒメ(레벨 4)

-- 상대가 【ガード】에 쓸 레벨: 공개된 곳(트래시·에나)의 상대 가드 카드에서 가장 많은 레벨. 못 봤으면 1
local function guard_level(s)
  local n = {}
  for _, zone in ipairs({"trash", "ena"}) do
    for _, cid in ipairs(s:cids(OPP, zone)) do
      local c = cid ~= 0 and s:card(cid)
      if c and c.guard then n[c.level] = (n[c.level] or 0) + 1 end
    end
  end
  local best, most = 1, 0
  for lv, k in pairs(n) do
    if k > most or (k == most and lv < best) then best, most = lv, k end
  end
  return best
end

local function main_window(r, s)
  -- 월건이 장에 없을 때만 월드엔드(키는 한 장)
  local gekken_on = s:has(ME, "key", GEKKEN)
  local we = s:option(ACT_KEY, WORLD_END)
  if we and not gekken_on and not s:has(ME, "lrig_deck", GEKKEN) then s:prefer(we, "tama.world_end_key", 50) end
  -- 월건 【起】(키를 트래시에, 같은 레벨 2장 서치)은 「유연하게」 일찍 쓴다. 키를 아끼는 범용 감점(key_sacrifice)을 덮는다.
  -- 3레벨까지 아끼는 규칙(tama.gekken_keep)은 미러 A/B 2000판에서 손해였다(켬 47.1%, 끔 57.5%, 2026-12-03)
  if gekken_on then
    for i, o in ipairs(r.options) do
      if o.kind == ACT_ABILITY and o.cid == GEKKEN then s:prefer(i, "tama.gekken_search_early", 8) end
    end
  end
end

function on_request(r, s)
  if r.hint == HINT_MAIN then return main_window(r, s) end
  -- 어택 페이즈: 축륜 【起】(엑시드 2, 덱에서 암·웨폰을 장에). 빈 칸이 있으면
  if r.hint == HINT_PRE_ATTACK then
    local empty = 3 - s:count(ME, "signi_left") - s:count(ME, "signi_center") - s:count(ME, "signi_right")
    for i, o in ipairs(r.options) do
      if o.kind == ACT_ABILITY and o.cid == SHUKURIN and empty > 0 then s:prefer(i, "tama.shukurin_search", 20) end
    end
    return
  end
  -- 축륜이 어택할 때 다운할 시그니: 상대 가드 레벨과 같은 레벨(그 레벨로 【ガード】할 수 없다)
  if r.type == REQ_CARDS and r.source == SHUKURIN then
    local lv = guard_level(s)
    for i, o in ipairs(r.options) do
      local c = s:card(o.cid)
      if c and c.level == lv then s:prefer(i, "tama.shukurin_down_guard_level", 30) end
    end
    return
  end
end
