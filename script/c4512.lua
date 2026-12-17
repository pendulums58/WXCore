-- WXDi-CP01-033 コード２４３４　町田ちま
-- 【出】：あなたのデッキの一番下のカードをトラッシュに置く。そのカードが＜バーチャル＞のシグニの場合、次の対戦相手のターン終了時まで、このシグニのパワーを＋5000する。そのカードが《コード２４３４　町田ちま》の場合、この効果を繰り返す。
-- ライフバースト：あなたのデッキの上からカードを３枚見る。その中からシグニ１枚を公開し手札に加えるか場に出し、残りを好きな順番でデッキの一番下に置く。
local s,id=GetID()
local virtual=aux.ClassFilter(0,RACE_VIRTUAL)

local CHIMA=4512  -- 《コード２４３４　町田ちま》
function s.initial_effect(c)
  -- 「繰り返す」는 덱 맨 아래를 트래시에 두는 것부터(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    repeat
      local x=Duel.GetDeckbottomGroup(tp,1):GetFirst()
      if not x then return end
      Duel.SendToTrash(x,REASON_EFFECT)
      if virtual(x) and h:IsLocation(LOCATION_SIGNI) then
        -- [まで] 次の対戦相手のターン終了時まで
        local e1=aux.AddPower(e,h,5000)
        e1:SetReset(RESET_PHASE+PHASE_END,2)
      end
    until not x:IsCardName(CHIMA)
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,3)
    if g:GetCount()==0 then return end
    Duel.ConfirmCards(tp,g)
    local x=Duel.SelectCards(tp,g:Filter(Card.IsSigni,nil),0,1):GetFirst()
    if x then
      Duel.RevealCards(Group.CreateGroup(x))
      if Duel.SelectOption(tp,x,aux.STR.TO_HAND,aux.STR.TO_FIELD)==0 or not Duel.PutOnField(x,tp) then Duel.SendToHand(x) end
    end
    local rest=g:Filter(function(y) return y:IsLocation(LOCATION_MDECK) end,nil)
    if rest:GetCount()>0 then Duel.SendToDeckBottom(Duel.SelectOrder(tp,rest),false) end
  end)
  c:RegisterEffect(lb)
end
