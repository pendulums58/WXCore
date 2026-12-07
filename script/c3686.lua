-- WX25-CD1-04 小鳥遊ホシノ(水着)[水上支援]
-- 【起】《ターン１回》《緑》《無》：あなたの緑のシグニ１体を対象とし、ターン終了時まで、それは【Ｓランサー】を得る。
-- 【起】《ゲーム１回》《緑》《無》：あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
-- 【絆起】《ゲーム１回》《緑×0》：あなたのエナゾーンからシグニを３枚まで対象とし、それらを場に出す。ターン終了時まで、あなたのすべてのシグニのパワーを＋3000する。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetEnaCost("{G}{C}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_GREEN) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.GrantKeyword(e,tc,EFFECT_S_LANCER) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetEnaCost("{G}{C}")
  e2:SetOperation(function(e,tp)
    aux.ShuffleDeck(tp)
    local top=Duel.GetDecktopGroup(tp,1)
    if top:GetCount()>0 then Duel.SendToLife(top,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetCondition(aux.BondCon())
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,3,nil)
  end)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetTargets():Filter(function(x) return x:IsRelateToEffect(e) and x:IsLocation(LOCATION_ENA) end,nil)
    if g:GetCount()>0 then
      Duel.SetSelectCheck(function(sg) return Duel.CanPutAll(sg,tp) end)
      for x in Duel.SelectCards(tp,g,g:GetCount(),g:GetCount()):Iter() do Duel.PutOnField(x,tp) end
    end
    -- [まで] ターン終了時まで. 처리할 때 장에 있던 시그니
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SZONE,0,nil):Iter() do aux.AddPower(e,x,3000) end
  end)
  c:RegisterEffect(e3)
end
