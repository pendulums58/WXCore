-- WXDi-P15-052 羅星姫　フラドウズ//THE DOOR
-- 【起】《緑》：あなたの場に《闘争者カーニバル　#T#》がいる場合、以下の２つから１つを選ぶ。
-- ①ターン終了時まで、このシグニは【ランサー】を得る。②このターンにあなたが《コインアイコン》を合計３枚以上支払っていた場合、ターン終了時まで、このシグニは【Ｓランサー】を得る。
-- 【起】《コインアイコン》：次の対戦相手のターン終了時まで、このシグニのパワーを＋3000する。
-- ライフバースト：対戦相手のパワー7000以上のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
s.tou=aux.ClassFilter(SYS_TOUSOUHA,0)  -- ＜闘争派＞のシグニ
function s.initial_effect(c)
  -- ベット한 코인도 낸 수에 든다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetRange(LOCATION_SZONE)
  e1:SetEnaCost("{G}")
  e1:SetCondition(function(e,tp) return Duel.GetMatchingGroup(function(x) return x:IsCardName(5873) end,tp,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SZONE,0,nil):GetCount()>0 end)
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then aux.GrantKeyword(e,h,EFFECT_LANCER)  -- [まで] ターン終了時まで
    elseif Duel.GetCoinsPaid(tp)>=3 then aux.GrantKeyword(e,h,EFFECT_S_LANCER) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCoinCost(1)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    -- [まで] 다음 상대 턴 종료 시까지
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_POWER)
    e1:SetValue(3000)
    e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=7000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e3:SetOperation(aux.BanishOp)
  c:RegisterEffect(e3)
end
