-- WXDi-P11-063 無心の豪圧
-- 対戦相手のパワー12000以下のシグニ１体を対象とし、それをバニッシュする。このスペルをチェックゾーンからあなたの《幻怪姫　エクス//メモリア》か《中装　デウス//メモリア》か《コードライド　マキナ//メモリア》１体の下に置いてもよい。
-- 【自】：このカードがシグニの下に置かれたとき、ターン終了時まで、このカードの上にあるシグニのパワーを＋2000する。
-- ライフバースト：対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetTarget(aux.BanishPowerTarget(12000))
  e1:SetOperation(function(e,tp)
    aux.BanishOp(e,tp)
    local me=e:GetHandler()
    local hosts=Duel.GetMatchingGroup(function(x) return x:IsSigni() and (x:IsCardName(5599) or x:IsCardName(863) or x:IsCardName(5623)) end,tp,LOCATION_SZONE,0,nil)
    if not me:IsLocation(LOCATION_CHECK) or hosts:GetCount()==0 or not Duel.SelectYesNo(tp) then return end
    Duel.PutUnder(Duel.SelectCards(tp,hosts,1,1):GetFirst(),me)
  end)
  c:RegisterEffect(e1)
  -- 어느 효과로 아래에 놓였든(デウス//メモリア의 【出】로 패에서 놓아도)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PUT_UNDER)
  e2:SetRange(LOCATION_UNDER)
  e2:SetOperation(function(e)
    local host=e:GetHandler():GetHost()
    if host and host:IsSigni() and host:IsLocation(LOCATION_SZONE) then aux.AddPower(e,host,2000) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(aux.BanishOp)
  c:RegisterEffect(e3)
end
