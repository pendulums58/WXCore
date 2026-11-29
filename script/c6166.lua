-- WXEX2-53 羅菌姫　アクダマ
-- 【出】《黒》：このシグニをチアガールにする。
-- 【起】《ターン１回》《黒》：あなたのトラッシュから＜微菌＞のシグニ１枚を対象とし、それを手札に加える。
-- 【起】対戦相手の場にある【ウィルス】２つを取り除く：このシグニをトラッシュから場に出す。
-- ライフバースト：あなたのトラッシュから＜微菌＞のシグニ１枚を対象とし、それを手札に加えるか場に出す。
local s,id=GetID()
s.bikin=aux.ClassFilter(0,RACE_BIKIN)
function s.initial_effect(c)
  aux.AddCheer(c,aux.Ability(id,0),"{B}")
  -- 코스트로 버린 카드도(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCountLimit(1)
  e2:SetEnaCost("{B}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.bikin,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_TRASH)
  e3:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local function vzones()
      local t={}
      for _,z in ipairs(Duel.GetSigniZones(1-tp)) do if Duel.HasVirus(z) then t[#t+1]=z end end
      return t
    end
    if chk==0 then return #vzones()>=2 end
    for _=1,2 do
      local z=Duel.SelectZone(tp,vzones())
      if z then Duel.RemoveVirus(z) end
    end
  end)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_TRASH) then Duel.PutOnField(h,tp) end
  end)
  c:RegisterEffect(e3)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,s.bikin,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e9:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if Duel.SelectOption(tp,tc,aux.Stringid(id,0),aux.Stringid(id,1))==0 then Duel.SendToHand(tc,REASON_EFFECT) else Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e9)
end
