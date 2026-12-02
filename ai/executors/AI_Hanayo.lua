-- AI_Hanayo(하나요 AI, 올스타) executor. 운영(사용자, 2026-12-03):
--   1레벨에 그로우해 코인을 얻으면 즉시 創鍵の巫女 マユ(마유 키). 2레벨에 그로우하면 炎真爛漫.
--   어그로: 炎真爛漫의 가드 제약과 저레벨 원자 시그니로 초반부터 공격, 필요하면 西部の銃声 등 번으로 마무리.
-- 규칙은 가산점(s:prefer)이다. 이름 붙은 가산점(x.<이름>)은 학습이 고친다

local MAYU_KEY = 630   -- 創鍵の巫女 マユ(키, 코인 1)
local ENJIN = 6704     -- 炎真爛漫(아츠, 코스트 0, センタールリグが＜花代＞)
local GUNSHOT = 2491   -- 西部の銃声(스펠, 대미지 1)

-- 상대가 【ガード】에 쓸 레벨: 공개된 곳(트래시·에나)의 상대 가드 카드에서 가장 많은 레벨. 못 봤으면 1(サーバント 대부분)
local function guard_level(s)
  local n = {}
  for _, zone in ipairs({"trash", "ena"}) do
    for _, cid in ipairs(s:cids(OPP, zone)) do
      local c = cid ~= 0 and s:card(cid)
      if c and c.guard then n[c.level] = (n[c.level] or 0) + 1 end
    end
  end
  local best, most = param("hanayo.guard_level_default", 1), 0
  for lv, k in pairs(n) do
    if k > most or (k == most and lv < best) then best, most = lv, k end
  end
  return best
end

function on_request(r, s)
  -- 炎真爛漫으로 얻은 능력: 어택 페이즈 개시 시 숫자 선언 → 그 레벨로 【ガード】할 수 없다
  if r.hint == HINT_DECLARE then
    local lv = guard_level(s)
    for i, o in ipairs(r.options) do
      if o.value == lv then s:prefer(i, "hanayo.declare_guard_level", 50) end
    end
    return
  end
  if r.hint ~= HINT_MAIN then return end
  -- 코인이 생기면 바로 마유 키(키 선택지는 코인을 낼 수 있을 때만 나온다)
  local key = s:option(ACT_KEY, MAYU_KEY)
  if key then s:prefer(key, "hanayo.mayu_key", 60) end
  -- 2레벨이 되면 炎真爛漫(이 게임 동안 가드 제약)
  local enjin = s:option(ACT_USE, ENJIN)
  if enjin and s:level(ME) >= 2 then s:prefer(enjin, "hanayo.enjin", 60) end
  -- 상대 라이프가 0이면 西部の銃声으로 끝낸다
  local gun = s:option(ACT_USE, GUNSHOT)
  if gun and s:life(OPP) == 0 then s:prefer(gun, "hanayo.gunshot_finish", 200) end
end
