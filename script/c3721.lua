-- WX25-CP1-007 ネバーランドでつかまえて
-- あなたのデッキの上からカードを３枚トラッシュに置いてもよい。その後、あなたのトラッシュから＜ブルアカ＞のシグニを３枚まで対象とし、それらを手札に加える。
-- 《リコレクトアイコン》［４枚以上］追加で０～１０の数字１つを宣言する。対戦相手のデッキの上からカードを宣言した数字に等しい枚数トラッシュに置く。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 《リコレクトアイコン》: 루리그 트래시의 아츠 장수. 쓰는 중인 이 아츠는 체크 존이라 세지 않는다(FAQ 1)
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetOperation(function(e,tp)
    local top=Duel.GetDecktopGroup(tp,3)
    if top:GetCount()==3 and Duel.SelectYesNo(tp) then Duel.SendToTrash(top,REASON_EFFECT) end
    -- 「その後」의 대상은 트래시에 둔 뒤에 고른다(FAQ 2)
    local g=Duel.SelectTarget(tp,function(x) return x:IsSigni() and ba(x) end,tp,LOCATION_TRASH,0,0,3,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
    if recollect(tp,4) then
      local n=Duel.AnnounceNumber(tp,0,10)
      local og=Duel.GetDecktopGroup(1-tp,n)
      if n>0 and og:GetCount()>0 then Duel.SendToTrash(og,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e1)
end
