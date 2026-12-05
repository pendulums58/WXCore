-- WXDi-P12-052 コードオーダー　ズットモ//ディソナ
-- 【常】：あなたの場に《メル＝椿姫》がいるかぎり、このシグニのパワーはこのシグニの下にあるカード１枚につき＋5000される。
-- 【自】：あなたのアタックフェイズ開始時、このシグニの下から《ディソナアイコン》のカードを１枚までエナゾーンに置く。
-- 【出】：あなたのデッキの上からカードを２枚このシグニの下に置く。（表向きで置く）
-- 【起】《コインアイコン》《コインアイコン》《コインアイコン》《コインアイコン》《コインアイコン》：ターン終了時まで、このシグニは【ランサー】を得る。
-- ライフバースト：対戦相手のパワー7000以上のシグニ１体を対象とし、それをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(function(x) return x:IsCardName(5636) end,e:GetHandlerPlayer(),LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e1:SetValue(function(e) return 5000*e:GetHandler():GetUnderGroup():GetCount() end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e2:SetOperation(function(e,tp)
    local g=e:GetHandler():GetUnderGroup():Filter(function(x) return x:IsSetCard(SET_DISSONA) end,nil)
    if g:GetCount()==0 then return end
    local pick=Duel.SelectCards(tp,g,0,1)
    if pick:GetCount()>0 then Duel.SendToEna(pick) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local top=Duel.GetDecktopGroup(tp,2)
    if top:GetCount()>0 and h:IsLocation(LOCATION_SZONE) then Duel.PutUnder(h,top) end
  end)
  c:RegisterEffect(e3)
  local e4=Effect.CreateEffect(c)
  e4:SetType(EFFECT_TYPE_IGNITION)
  e4:SetDescription(aux.Ability(id,3))
  e4:SetRange(LOCATION_SZONE)
  e4:SetCoinCost(5)
  e4:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,h,EFFECT_LANCER) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e4)
  local e5=Effect.CreateEffect(c)
  e5:SetType(EFFECT_TYPE_LIFEBURST)
  e5:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()>=7000 end,tp,0,LOCATION_SZONE,1,1,nil)
  end)
  e5:SetOperation(aux.BanishOp)
  c:RegisterEffect(e5)
end
