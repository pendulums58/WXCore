-- AI_Umr(움르 AI, 올스타) executor. 운영(사용자, 2026-12-03):
--   双獄の閻魔 ウリス＆カーニバル(쌍옥키)는 쓸 만한 카드가 트래시에 떨어지면 바로 열어 회수하고 트래시를 쌓는다. 필요하면 트래시가 없어도 연다.
--   덱을 밀며 쌓인 트래시를 고대병기의 【出】로 덱에 돌려 어드밴티지를 얻고 견제하거나, 트래시에서 시그니를 꺼내 전선을 유지한다.
--   コードアンチ メイジ·カイヅカ는 트래시에서 발동하는 방어 수단이라 덱을 돌릴 때 주의(트래시에 남긴다).
-- 규칙은 가산점(s:prefer). 이름 붙은 가산점(x.<이름>)은 학습이 고친다

local KEY = 6994         -- 双獄の閻魔 ウリス＆カーニバル(키)
local MAGE = 125         -- コードアンチ メイジ(트래시에서 【起】)
local KAIZUKA = 190      -- コードアンチ カイヅカ(트래시에서 【自】)
local NEBULA = 1170      -- コードアンチ ネビュラ(트래시에서 【起】)
local HELLBOROS = 2549   -- コードアンシエンツ ヘルボロス(【起】 트래시에서 꺼냄)
local FROM_TRASH = {[MAGE] = true, [KAIZUKA] = true, [NEBULA] = true}
-- 트래시를 덱으로 돌리는 효과의 카드: ブラウン·ナイトゴン 【出】, ウムル＝フィーラ 【起】
local RETURNERS = {[6187] = true, [6081] = true, [6055] = true}

local SIGNI, BLACK = 2, 16

local function empty_zones(s)
  return 3 - s:count(ME, "signi_left") - s:count(ME, "signi_center") - s:count(ME, "signi_right")
end

-- 트래시에 회수할 만한 흑 시그니(레벨 3 이상, 트래시에서 쓰는 카드 제외)가 있나
local function good_in_trash(s)
  for _, cid in ipairs(s:cids(ME, "trash")) do
    local c = s:card(cid)
    if c and (c.type & SIGNI) ~= 0 and (c.color & BLACK) ~= 0 and c.level >= 3 and not FROM_TRASH[cid] then return true end
  end
  return false
end

function on_request(r, s)
  if r.hint == HINT_MAIN then
    local k = s:option(ACT_KEY, KEY)
    if k then s:prefer(k, good_in_trash(s) and "umr.key_with_target" or "umr.key_anyway", good_in_trash(s) and 50 or 10) end
    return
  end
  -- 어택 페이즈(내 어택 전·상대 어택 전 방어): 트래시에서 꺼내는 【起】로 빈 칸을 채운다
  if r.hint == HINT_PRE_ATTACK or r.hint == HINT_DEFENSE then
    if empty_zones(s) == 0 then return end
    for i, o in ipairs(r.options) do
      if o.kind == ACT_ABILITY and o.cid == MAGE then s:prefer(i, r.hint == HINT_DEFENSE and "umr.mage_block" or "umr.mage_attack", r.hint == HINT_DEFENSE and 30 or 15) end
      if o.kind == ACT_ABILITY and o.cid == HELLBOROS and r.hint == HINT_PRE_ATTACK then s:prefer(i, "umr.hellboros_revive", 20) end
    end
    return
  end
  if r.type ~= REQ_CARDS then return end
  -- 쌍옥키 【出】: 트래시에서 흑 카드 회수. 고레벨, 트래시에서 쓰는 카드는 남긴다
  if r.source == KEY then
    for i, o in ipairs(r.options) do
      local c = s:card(o.cid)
      if FROM_TRASH[o.cid] then s:prefer(i, "umr.key_keep_trash_user", -40)
      elseif c and (c.type & SIGNI) ~= 0 then s:prefer(i, "umr.key_high_level", 5 * c.level) end
    end
    return
  end
  -- 트래시를 덱으로 돌릴 때 메이지·카이즈카·네뷸라는 트래시에 남긴다
  if RETURNERS[r.source] then
    for i, o in ipairs(r.options) do
      if FROM_TRASH[o.cid] then s:prefer(i, "umr.keep_trash_user", -40) end
    end
  end
end
