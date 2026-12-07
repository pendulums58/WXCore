-- WX25-CP1-069 小塗マキ
-- 【自】：あなたのアタックフェイズ開始時、手札を１枚捨ててもよい。そうした場合、このターン、あなたの青の＜ブルアカ＞のシグニが対戦相手のライフクロス１枚をクラッシュしたとき、対戦相手は手札を１枚捨てる。
-- 【絆常】：このシグニのパワーは＋4000される。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end  -- ＜ブルアカ＞
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    if Duel.GetMatchingGroup(nil,tp,LOCATION_HAND,0,nil):GetCount()==0 or not Duel.SelectYesNo(tp)
      or Duel.SendToTrash(Duel.SelectDiscard(tp,1,1),REASON_EFFECT+REASON_DISCARD)==0 then return end
    -- [の間] このターン. 크러시 한 장마다(【ダブルクラッシュ】면 2번, FAQ 1)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_CRUSHED)
    g:SetCondition(function(e2,tp2,eg,ep)
      local x=Duel.GetCrusher()
      return ep~=tp and x and x:GetControler()==tp and x:IsSigni() and x:IsColor(COLOR_BLUE) and ba(x)
    end)
    g:SetOperation(function() aux.Discard(1-tp,1) end)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e1)
  -- [の間] 【絆常】
  local eb=Effect.CreateEffect(c)
  eb:SetType(EFFECT_TYPE_SINGLE)
  eb:SetDescription(aux.Ability(id,1))
  eb:SetCode(EFFECT_UPDATE_POWER)
  eb:SetRange(LOCATION_SIGNI)
  eb:SetCondition(aux.BondCon())
  eb:SetValue(4000)
  c:RegisterEffect(eb)
end
