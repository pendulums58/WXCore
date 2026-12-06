-- WX24-P4-014 閃華繚乱　花代・肆
-- 【常】：このルリグはあなたのルリグトラッシュにあるレベル３の＜花代＞と同じカード名としても扱い、そのルリグの【自】能力を得る。
-- 【出】エクシード４：あなたの手札が４枚より少ない場合、その差の分だけカードを引く。
-- 【起】《ゲーム１回》アンビション《赤×0》：《リコレクトアイコン》［４枚以上］以下の２つから１つを選ぶ。①対戦相手のライフクロス１枚をクラッシュする。②対戦相手のライフクロスが０枚の場合、対戦相手は自分のルリグデッキからカード１枚をルリグトラッシュに置く。
local s,id=GetID()
local function recollect(tp,n) return Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=n end
function s.initial_effect(c)
  -- [の間] 【常】 루리그 트래시에 있는 레벨 3 ＜花代＞의 이름으로도 취급하고, 그 【自】 능력을 얻는다(FAQ 1)
  local function lv3(e,l) return l:IsType(TYPE_LRIG) and l:GetLevel()==3 and l:IsLrigType(LRIG_HANAYO) end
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
    local n=4-Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()
    if n>0 then Duel.Draw(tp,n) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  -- 크래프트는 카드가 아니라 고를 수 없다(FAQ 2)
  e2:SetOperation(function(e,tp)
    if not recollect(tp,4) then return end
    if e:GetLabel()==0 then Duel.Crush(1-tp,1) return end
    if Duel.GetMatchingGroup(nil,1-tp,LOCATION_LIFE,0,nil):GetCount()>0 then return end
    local g=Duel.GetMatchingGroup(function(x) return not x:IsType(TYPE_CRAFT) end,1-tp,LOCATION_LDECK,0,nil)
    local x=Duel.SelectCards(1-tp,g,1,1)
    if x:GetCount()>0 then Duel.SendToLrigTrash(x) end
  end)
  c:RegisterEffect(e2)
end
