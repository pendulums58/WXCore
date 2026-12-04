-- WXDi-P07-038 ナナシ・ご選択
-- 【起】《ターン１回》対戦相手の場にある【ウィルス】１つを取り除く：以下の３つから１つを選ぶ。
-- ①あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加える。
-- ②対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－10000する。
-- ③【エナチャージ２】
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_ASSIST)
  e1:SetCountLimit(1)
  e1:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local zs={}
    for _,z in ipairs(Duel.GetSigniZones(1-tp)) do if Duel.HasVirus(z) then zs[#zs+1]=z end end
    if chk==0 then return #zs>0 end
    local z=Duel.SelectZone(tp,zs)
    if z then Duel.RemoveVirus(z) end
  end)
  e1:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))) end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m==0 then
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
    elseif m==1 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then aux.AddPower(e,tc,-10000) end  -- [まで] ターン終了時まで
    else
      Duel.EnaCharge(tp,2)
    end
  end)
  c:RegisterEffect(e1)
end
