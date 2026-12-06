-- WX24-P4-023 死界の閻魔　ウリス
-- 【常】：このルリグはあなたのルリグトラッシュにあるレベル３の＜ウリス＞と同じカード名としても扱い、そのルリグの【自】能力を得る。
-- 【出】エクシード４：あなたのトラッシュから《ガードアイコン》を持たないシグニを２枚まで対象とし、それらを手札に加える。
-- 【起】《ゲーム１回》デザイア　シグニ１体を場からトラッシュに置く：《リコレクトアイコン》［４枚以上］対戦相手は、手札をすべて捨てるか、自分のエナゾーンにあるすべてのカードをトラッシュに置かないかぎり、自分のすべてのシグニをトラッシュに置く。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  -- [の間] 【常】 루리그 트래시에 있는 레벨 3 ＜ウリス＞의 이름으로도 취급하고, 그 【自】 능력을 얻는다(FAQ 1)
  local function lv3(e,l) return l:IsType(TYPE_LRIG) and l:GetLevel()==3 and l:IsLrigType(LRIG_URITH) end
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_ADD_NAME)
  e0:SetRange(LOCATION_LRIG)
  e0:SetTarget(lv3)
  c:RegisterEffect(e0)
  local g0=Effect.CreateEffect(c)
  g0:SetType(EFFECT_TYPE_SINGLE)
  g0:SetDescription(aux.Ability(id,0))
  g0:SetCode(EFFECT_GAIN_ABILITIES)
  g0:SetRange(LOCATION_LRIG)
  g0:SetTargetRange(LOCATION_LTRASH,0)
  g0:SetValue(ABILITY_AUTO)
  g0:SetTarget(lv3)
  c:RegisterEffect(g0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetExceedCost(4)
  e1:SetOperation(function(e,tp)
    local g=Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,2,nil)
    if g:GetCount()>0 then Duel.SendToHand(g) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil)
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  -- 0장이어도 고를 수 있다(FAQ 2·3)
  e2:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    local o=1-tp
    local k=Duel.SelectOption(o,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    if k==0 then
      local h=Duel.GetMatchingGroup(nil,o,LOCATION_HAND,0,nil)
      if h:GetCount()>0 then Duel.SendToTrash(h,REASON_EFFECT+REASON_DISCARD) end
    elseif k==1 then
      local en=Duel.GetMatchingGroup(nil,o,LOCATION_ENA,0,nil)
      if en:GetCount()>0 then Duel.SendToTrash(en,REASON_EFFECT) end
    else
      local sg=Duel.GetMatchingGroup(Card.IsSigni,o,LOCATION_SIGNI,0,nil)
      if sg:GetCount()>0 then Duel.SendToTrash(sg,REASON_EFFECT) end
    end
  end)
  c:RegisterEffect(e2)
end
