-- SPDi07-04 MC.LION-3rdVerse
-- 【チーム】＜Card Jockey＞
-- 【チーム出】：あなたのデッキの上からカードを４枚見る。その中からカードを２枚まで手札に加え、残りをトラッシュに置く。
-- 【起】《ゲーム１回》《白×0》：ターン終了時まで、このルリグは「【自】：このルリグがアタックしたとき、そのアタック終了時、そのアタックによって対戦相手にダメージが与えられていなかった場合、あなたのアップ状態のレベル２のルリグ１体をダウンしてもよい。そうした場合、このルリグをアップする。」を得る。
local s,id=GetID()
s.team="Card Jockey"
function s.initial_effect(c)
  -- 덱이 2장 이하면 그만큼(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetCondition(function(e,tp) return Duel.IsTeam(tp,s.team) end)
  e1:SetOperation(function(e,tp)
    local _,rest=aux.ExcavateToHand(tp,4,nil,0,2,true)
    if rest:GetCount()>0 then Duel.SendToTrash(rest,REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    -- [まで] ターン終了時まで 얻은 【自】. 업한 뒤 다시 어택하면 또 트리거한다(FAQ 3)
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,2))
    g:SetCode(EVENT_ATTACK)
    g:SetOperation(function(e2,tp2)
      local lrig=e2:GetHandler()
      local done=false
      local d=Effect.CreateEffect(lrig)
      d:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      d:SetDescription(aux.Ability(id,2))
      d:SetCode(EVENT_ATTACK_END)
      d:SetCondition(function() return not done end)
      d:SetOperation(function(e3,tp3)
        done=true
        if Duel.IsAttackDamaged() then return end
        local lv2=Duel.GetMatchingGroup(function(x) return x:IsUp() and x:GetLevel()==2 end,tp3,LOCATION_LRIG+LOCATION_ASSIST,0,nil)
        if lv2:GetCount()==0 or not Duel.SelectYesNo(tp3) then return end
        Duel.Down(Duel.SelectCards(tp3,lv2,1,1):GetFirst())
        if lrig:IsLocation(LOCATION_LRIG) then Duel.Up(lrig) end
      end)
      d:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(d,tp2)
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e2)
end
