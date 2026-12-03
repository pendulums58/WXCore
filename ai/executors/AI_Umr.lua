-- AI_Umr(움르 AI, 올스타) executor. 운영(사용자, 2026-12-03):
--   双獄の閻魔 ウリス＆カーニバル(쌍옥키)는 쓸 만한 카드가 트래시에 떨어지면 바로 열어 회수하고 트래시를 쌓는다. 필요하면 트래시가 없어도 연다.
--   덱을 밀며 쌓인 트래시를 고대병기의 【出】로 덱에 돌려 어드밴티지를 얻고 견제하거나, 트래시에서 시그니를 꺼내 전선을 유지한다.
--   コードアンチ メイジ·カイヅカ는 트래시에서 발동하는 방어 수단이라 덱을 돌릴 때 주의(트래시에 남긴다).
-- 규칙은 가산점(s:prefer). 이름 붙은 가산점(x.<이름>)은 학습이 고친다
-- 카드 점수표가 켜진 뒤 효과가 없거나 손해인 규칙(쌍옥키 열기·메이지·헬보로스 【起】·회수 고레벨)은 뺐다(A5h, 2026-12-03)

local KEY = 6994         -- 双獄の閻魔 ウリス＆カーニバル(키)
local MAGE = 125         -- コードアンチ メイジ(트래시에서 【起】)
local KAIZUKA = 190      -- コードアンチ カイヅカ(트래시에서 【自】)
local NEBULA = 1170      -- コードアンチ ネビュラ(트래시에서 【起】)
local FROM_TRASH = {[MAGE] = true, [KAIZUKA] = true, [NEBULA] = true}
-- 트래시를 덱으로 돌리는 효과의 카드: ブラウン·ナイトゴン 【出】, ウムル＝フィーラ 【起】
local RETURNERS = {[6187] = true, [6081] = true, [6055] = true}

function on_request(r, s)
  if r.type ~= REQ_CARDS then return end
  -- 쌍옥키 【出】: 트래시에서 흑 카드 회수. 트래시에서 쓰는 카드는 남긴다
  if r.source == KEY then
    for i, o in ipairs(r.options) do
      if FROM_TRASH[o.cid] then s:prefer(i, "umr.key_keep_trash_user", -40) end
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
