-- WXK08-025 コードＶＬ　鈴鹿詩子
-- 【常】：対戦相手はアンコールとベットをできない。
-- 【自】：このシグニがアタックしたとき、ターン終了時まで、対戦相手のすべてのシグニは能力を失う。
-- 【出】《無》《無》：あなたのデッキの上からカードを４枚公開する。その中から共通するクラスを持つシグニ２枚を手札に加え、残りを好きな順番でデッキの一番下に置く。
-- ライフバースト：カードを１枚引く。あなたのライフクロスが４枚以下の場合、追加で【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_FIELD)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_NO_ENCORE_BET)
  e0:SetRange(LOCATION_SZONE)
  e0:SetTargetRange(0,1)
  c:RegisterEffect(e0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp,eg)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_LOSE_ABILITY)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:GrantEffect(e1)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}{C}")
  e2:SetOperation(function(e,tp,eg)
    local g=Duel.GetDecktopGroup(tp,4)
    if g:GetCount()==0 then return end
    Duel.RevealCards(g)
    local s=g:Filter(Card.IsSigni,nil)
    Duel.SetSelectCheck(function(sg) return sg:GetCount()==0 or sg:GetCount()==2 and aux.ShareClass(sg) end)
    local pick=s:GetCount()>=2 and Duel.SelectCards(tp,s,0,2) or Group.CreateGroup()
    if pick:GetCount()==2 then Duel.SendToHand(pick) end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(e2)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp,eg)
    Duel.Draw(tp,1)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_LIFE,0,nil):GetCount()<=4 then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e9)
end
