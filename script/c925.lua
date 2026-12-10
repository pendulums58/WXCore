-- SPDi43-02 まほまほ☆さんさんちくちく
-- 【自】：あなたのアタックフェイズ開始時、対戦相手が手札を２枚捨てないかぎり、あなたは以下の２つから１つを選ぶ。①対戦相手のデッキの上からカードを８枚トラッシュに置く。②対戦相手のライフクロスが０枚の場合、対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－10000する。
-- 【起】《ゲーム１回》永遠♡不滅☆宣言《黒×0》：対戦相手は手札をすべてルリグゾーンに裏向きで置く。ターン終了時、対戦相手はそれらのカードを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    local o=1-tp
    if Duel.GetMatchingGroup(nil,o,LOCATION_HAND,0,nil):GetCount()>=2 and Duel.SelectYesNo(o) and aux.Discard(o,2)==2 then return end
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      Duel.SendToTrash(Duel.GetDecktopGroup(o,8),REASON_EFFECT)
    elseif Duel.GetMatchingGroup(nil,o,LOCATION_LIFE,0,nil):GetCount()==0 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,1,1,nil):GetFirst()
      if tc then aux.AddPower(e,tc,-10000) end  -- [まで] ターン終了時まで
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local o=1-tp
    local g=Duel.GetMatchingGroup(nil,o,LOCATION_HAND,0,nil)
    if g:GetCount()==0 then return end
    Duel.PutLrigFaceDown(g)
    -- 이 턴 종료 시 한 번
    local done=false
    local t=Effect.CreateEffect(e:GetHandler())
    t:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    t:SetDescription(aux.Ability(id,1))
    t:SetCode(EVENT_TURN_END)
    t:SetCondition(function() return not done end)
    t:SetOperation(function()
      done=true
      local back=g:Filter(function(x) return x:IsLocation(LOCATION_LRIG_FACEDOWN) end,nil)
      if back:GetCount()>0 then Duel.SendToHand(back) end
    end)
    Duel.RegisterEffect(t,tp)
  end)
  c:RegisterEffect(e2)
end
