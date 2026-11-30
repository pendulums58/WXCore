-- WXDi-P00-034 コード２４３４　本間ひまわり
-- 【自】：対戦相手のメインフェイズ開始時、あなたのデッキの一番上を公開する。そのカードが＜バーチャル＞のシグニの場合、ターン終了時まで、このシグニは【シャドウ】を得る。
-- 【起】《ターン１回》《白》：あなたのデッキの上からカードを３枚見る。その中からシグニ１枚を公開し手札に加え、１枚をデッキの一番上に戻し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_MAIN)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  -- 공개한 카드는 확인 뒤 뒷면으로 돌린다(FAQ 2)
  e1:SetOperation(function(e,tp)
    local g=aux.RevealTop(tp,1)
    local h=e:GetHandler()
    if g:Filter(aux.ClassFilter(0,RACE_VIRTUAL),nil):GetCount()>0 and h:IsLocation(LOCATION_SZONE) then
      aux.GrantKeyword(e,h,EFFECT_SHADOW)  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{W}")
  e2:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g:Filter(Card.IsSigni,nil),1,1)
    if x:GetCount()>0 then
      Duel.RevealCards(x)
      Duel.SendToHand(x)
    end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()==0 then return end
    local top=Duel.SelectCards(tp,rest,1,1):GetFirst()
    local bottom=rest:Filter(function(y) return y~=top end,nil)
    if bottom:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,bottom),false) end
    -- top은 그대로 덱 위에 남는다(나머지만 아래로)
  end)
  c:RegisterEffect(e2)
end
