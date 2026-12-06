-- WXEX2-47 電英の交流　ニコラテス
-- 【常】：アタックフェイズの間、あなたの【英知】能力の条件がこのシグニのレベルを参照する場合、このシグニのレベルは０～４であるとして扱う。
-- 【常】英知＝１５：このシグニはバニッシュされない。
-- 【出】《緑》：このシグニをチアガールにする。
-- 【起】《ターン１回》《緑》：あなたのデッキからレベルの異なる＜英知＞のシグニ２枚を探して場に出し、デッキをシャッフルする。
-- ライフバースト：対戦相手のレベル３以上のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
s.eichi=aux.ClassFilter(0,RACE_EICHI)
function s.initial_effect(c)
  -- [の間] 【常】 레벨 0~4로 다루는 것은 aux.EichiCon이 본다(치어 존도 센다. FAQ 2). 분류용 표시
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  c:RegisterEffect(e1)
  -- [の間] 【常】英知＝１５
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_NO_MOVE)
  e2:SetValue(NOMOVE_BANISH)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(aux.EichiCon(15))
  c:RegisterEffect(e2)
  aux.AddCheer(c,aux.Ability(id,2),"{G}")
  -- 2장을 같이 내지 못하면 하나도 내지 않는다(FAQ 3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetRange(LOCATION_SZONE)
  e4:SetCountLimit(1)
  e4:SetEnaCost("{G}")
  e4:SetOperation(function(e,tp)
    Duel.SetSelectCheck(function(g) return g:GetCount()==0 or (g:GetCount()==2 and aux.DistinctLevels(g) and Duel.CanPutAll(g,tp)) end)
    local g=aux.Search(tp,s.eichi,2)
    for x in g:Iter() do Duel.PutOnField(x,tp) end
    aux.ShuffleDeck(tp)
  end)
  c:RegisterEffect(e4)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()>=3 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e9:SetOperation(aux.BanishOp)
  c:RegisterEffect(e9)
end
