-- AI_Tama(타마 AI, 올스타) executor. 운영(사용자, 2026-12-03):
--   1턴에 코인을 얻어 月鍵の巫女(월건 키)를 연다. 같은 레벨 시그니 서치는 1턴에 2면(리미트 2)을 채울 레벨 1 두 장 확보용.
--   월건을 트래시에 보내는 추가 서치는 유연하게. 월건이 떨어진 뒤 코인이 생기면 劫末の唄鍵 ワールド・エンド(월드엔드 키).
--   극순 아크이기스·아이아스·치타이쿠로 면을 잡고, 암·웨폰의 업 능력으로 祝輪の巫女(축륜 타마)가 연속 공격.
-- 규칙은 가산점(s:prefer). 이름 붙은 가산점(x.<이름>)은 학습이 고친다

local GEKKEN = 1448      -- 月鍵の巫女 タマヨリヒメ(키)
local WORLD_END = 6980   -- 劫末の唄鍵 ワールド・エンド(키)
local SHUKURIN = 6114    -- 祝輪の巫女 タマヨリヒメ(레벨 4)
local WALL = {[1408] = true, [1407] = true, [1410] = true}  -- 아크이기스·아이아스·치타이쿠
local ATTACKERS = {[1245] = true, [126] = true}             -- 레벨 1 공격용: ハニエル·ミカムネ
local HANIEL = 1245  -- 探求の思想 ハニエル(【起】 다운·패 1장 버림: 레벨 2 이하 흰 시그니 서치)

local SIGNI = 2  -- 카드 종류 비트

-- 패의 레벨 lv 시그니 수
local function hand_signi(s, lv)
  local n = 0
  for _, cid in ipairs(s:cids(ME, "hand")) do
    local c = s:card(cid)
    if c and (c.type & SIGNI) ~= 0 and c.level == lv then n = n + 1 end
  end
  return n
end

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
  -- 하니엘 서치는 초반 장 채우기용: 센터 3레벨 이상이고 장이 꽉 찼으면 쓰지 않는다
  -- (사용자 관전 2026-12-03: 3레벨에서 Lv4를 버리고 Lv1을 서치했다. 다음 턴이 4레벨이라 Lv4를 잡고 있는 게 낫다)
  local full = s:count(ME, "signi_left") + s:count(ME, "signi_center") + s:count(ME, "signi_right") >= 3
  if full and s:level(ME) >= param("tama.haniel_stop_level", 3) then
    for i, o in ipairs(r.options) do
      if o.kind == ACT_ABILITY and o.cid == HANIEL then s:prefer(i, "tama.haniel_full_field", -20) end
    end
  end
  -- 월건이 장에 없을 때만 월드엔드(키는 한 장)
  local gekken_on = s:has(ME, "key", GEKKEN)
  local gk = s:option(ACT_KEY, GEKKEN)
  if gk then s:prefer(gk, "tama.gekken_key", 60) end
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
  -- 월건 【出】·【起】 서치: 1턴에 2면을 채우게 레벨 1 공격용 시그니를, 이미 2장이면 기본 판단
  if r.type == REQ_CARDS and r.source == GEKKEN then
    for i, o in ipairs(r.options) do
      local c = s:card(o.cid)
      if c and c.level == 1 and hand_signi(s, 1) < 2 then
        s:prefer(i, "tama.gekken_level1", ATTACKERS[o.cid] and 30 or 15)
      end
      if c and c.guard then s:prefer(i, "tama.gekken_not_guard", -10) end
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
  -- 면을 잡는 시그니(레벨 4)는 곧 낼 수 있을 때(센터 3레벨 이상)부터 에나·트래시로 보내지 않는다.
  -- 초반에는 당장 못 내니 에나로 보내도 된다(사용자 관전 2026-12-03: Lv4를 패에 남겨 장을 못 채웠다)
  if (r.hint == HINT_ENA_CHARGE or r.hint == HINT_DISCARD) and s:level(ME) >= param("tama.keep_wall_level", 3) then
    for i, o in ipairs(r.options) do
      if WALL[o.cid] then s:prefer(i, "tama.keep_wall", -40) end
    end
  end
end
