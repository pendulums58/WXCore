-- WX25-CP1-038 白洲アズサ(水着)
-- 【自】：あなたのアタックフェイズ開始時、あなたの場にあるすべてのシグニが＜ブルアカ＞の場合、対戦相手のシグニ１体を対象とし、それのパワーが5000以下の場合、それを手札に戻す。このターン終了時、それを場からトラッシュに置く。
-- 【起】《ダウン》：あなたのデッキの一番上を公開する。そのカードが＜ブルアカ＞の場合、カードを１枚引く。
-- 【絆出】：ターン終了時まで、対戦相手のすべてのシグニは【常】能力を失う。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
-- 「あなたの場にあるすべてのシグニが＜ブルアカ＞の場合」: 이 시그니 혼자여도 된다(FAQ 1)
local function all_ba(tp) return Duel.GetMatchingGroup(function(x) return x:IsSigni() and not ba(x) end,tp,LOCATION_SZONE,0,nil):GetCount()==0 end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and all_ba(tp) end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil)
  end)
  -- 파워는 처리할 때만 본다. 5000 이하면 바로 패로, 아니면 이 턴 종료 시 트래시로(FAQ 2)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if tc:GetPower()<=5000 then Duel.SendToHand(tc) return end
    local fid=tc:GetFieldID()
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_TURN_END)
    g:SetCondition(function() return tc:GetFieldID()==fid and tc:IsLocation(LOCATION_SIGNI) end)
    g:SetOperation(function() if tc:GetFieldID()==fid and tc:IsLocation(LOCATION_SIGNI) then Duel.SendToTrash(tc,REASON_EFFECT) end end)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCost(aux.SelfDownCost)
  e2:SetOperation(function(e,tp)
    local x=aux.RevealTop(tp,1):GetFirst()
    if x and ba(x) then Duel.Draw(tp,1) end
  end)
  c:RegisterEffect(e2)
  -- 처리할 때 장에 있던 시그니만(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetCode(EVENT_ON_PLAY)
  e3:SetCondition(aux.BondCon())
  e3:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,0,LOCATION_SZONE,nil):Iter() do
      -- [まで] ターン終了時まで
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_SINGLE)
      e1:SetCode(EFFECT_DISABLE_ABILITY)
      e1:SetValue(ABILITY_CONTINUOUS)
      e1:SetReset(RESET_PHASE+PHASE_END)
      x:RegisterEffect(e1)
    end
  end)
  c:RegisterEffect(e3)
end
