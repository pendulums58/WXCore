-- WXDi-P15-071 闘槍
-- ベット―《コインアイコン》《コインアイコン》《コインアイコン》
-- あなたの＜闘争派＞のシグニ１体を対象とし、ターン終了時まで、それは「【常】：このシグニは正面のシグニのパワーが8000以下であるかぎり、【ランサー】を得る。」を得る。あなたがベットしていた場合、代わりにそれは「【常】：【Ｓランサー】」を得る。
-- ライフバースト：【エナチャージ１】をする。その後、あなたのエナゾーンからシグニを１枚まで対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
s.tou=aux.ClassFilter(SYS_TOUSOUHA,0)  -- ＜闘争派＞のシグニ
function s.initial_effect(c)
  -- ベット하면 정면 파워와 관계없이 【Ｓランサー】만(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetBet(3)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.tou,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_SINGLE)
    if Duel.IsBet() then
      g:SetDescription(aux.Stringid(id,1))
      g:SetCode(EFFECT_S_LANCER)
    else
      g:SetDescription(aux.Stringid(id,0))
      g:SetCode(EFFECT_LANCER)
      g:SetCondition(function(e2)
        local f=e2:GetHandler():GetFrontCard()
        return f~=nil and f:IsSigni() and f:GetPower()<=8000
      end)
    end
    g:SetReset(RESET_PHASE+PHASE_END)
    tc:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,1,nil):GetFirst()
    if not tc then return end
    if Duel.CanPutAll(Group.CreateGroup(tc),tp) and Duel.SelectOption(tp,aux.STR.TO_HAND,aux.STR.TO_FIELD)==1 then Duel.PutOnField(tc,tp)
    else Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
