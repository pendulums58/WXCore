-- WXDi-P14-082 電音部　桜乃美々兎
-- 【自】：このシグニがアタックしたとき、対戦相手のパワー8000以下のシグニ１体を対象とし、あなたのエナゾーンから＜電音部＞のシグニ１枚をトラッシュに置いてもよい。そうした場合、それをバニッシュする。
-- 【自】：あなたのターン終了時、あなたのトラッシュに《電音部　水上雛》と《電音部　犬吠埼紫杏》がある場合、【エナチャージ１】をする。
-- 【起】エナゾーンから＜電音部＞のシグニ３枚をトラッシュに置く：ターン終了時まで、このシグニは【ダブルクラッシュ】を得る。（アタックによるダメージでライフクロスを２枚クラッシュする）
local s,id=GetID()
s.denon=aux.ClassFilter(0,RACE_DENONBU)  -- ＜電音部＞のシグニ
function s.initial_effect(c)
  -- 정면을 바니시하면 그 뒤 어택으로 데미지를 준다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetTarget(aux.BanishPowerTarget(8000))
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) or not (Duel.GetMatchingGroup(s.denon,tp,LOCATION_ENA,0,nil):GetCount()>=1) or not Duel.SelectYesNo(tp) then return end
    if (Duel.SendToTrash(Duel.SelectCards(tp,Duel.GetMatchingGroup(s.denon,tp,LOCATION_ENA,0,nil),1,1),REASON_EFFECT)==1) and tc:IsRelateToEffect(e) then Duel.Banish(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp
      and Duel.GetMatchingGroup(function(x) return x:IsCardName(5850) end,tp,LOCATION_TRASH,0,nil):GetCount()>0
      and Duel.GetMatchingGroup(function(x) return x:IsCardName(5852) end,tp,LOCATION_TRASH,0,nil):GetCount()>0 end)
  e2:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCost(aux.EnaTrashCost(3,s.denon))
  e3:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,h,EFFECT_DOUBLE_CRUSH) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e3)
end
