-- WXDi-P10-033 プリパラアイドル　真中らぁら
-- 【常】：対戦相手のターンの間、《プリパラアイドル　真中らぁら》以外のあなたの＜プリパラ＞のシグニのパワーを＋2000する。
-- 【出】《無》《無》：あなたのデッキの上からカードを５枚公開し、それらのカードをシャッフルしてデッキの一番下に置く。その後、対戦相手のシグニ１体を対象とし、以下から１つを選ぶ。①その中に＜プリパラ＞のシグニが１枚以上ある場合、それを手札に戻す。②その中に《プリパラアイドル　南みれぃ》と《プリパラアイドル　北条そふぃ》がある場合、それをトラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 같은 이름은 더하지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsClass(0,RACE_PRIPARA) and not x:IsCardName(id) end)
  e1:SetCondition(function(e) return Duel.GetTurnPlayer()~=e:GetHandlerPlayer() end)
  e1:SetValue(2000)
  c:RegisterEffect(e1)
  -- 공개해 덱 아래에 둔 뒤 대상을 고른다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{C}{C}")
  e2:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,5)
    local pri,miley,sophie=false,false,false
    for x in g:Iter() do
      pri=pri or (x:IsSigni() and x:IsClass(0,RACE_PRIPARA))
      miley=miley or x:IsCardName(5547)
      sophie=sophie or x:IsCardName(5545)
    end
    if g:GetCount()>0 then Duel.SendToDeckBottom(g,true) end
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    if not tc then return end
    if m==0 and pri then Duel.SendToHand(tc)
    elseif m==1 and miley and sophie then Duel.SendToTrash(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
