-- WXDi-P08-080 羅星　ハルッブ
-- 【自】：対戦相手のアタックフェイズ開始時、ターン終了時まで、対戦相手のすべてのレベル１のシグニは「【自】：このシグニがアタックしたとき、ターン終了時まで、このシグニのパワーを－8000する。」を得る。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－8000する。②あなたのトラッシュから《ガードアイコン》を持たないシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [まで] 그때의 레벨 1 시그니. 2체면 2번 얻는다(FAQ 2). 「アタックしたとき」가 먼저라 바니시되면 데미지 없음(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e1:SetOperation(function(e,tp)
    for x in Duel.GetMatchingGroup(function(y) return y:IsSigni() and y:GetLevel()==1 end,tp,0,LOCATION_SZONE,nil):Iter() do
      local g=Effect.CreateEffect(e:GetHandler())
      g:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
      g:SetDescription(aux.Stringid(id,2))
      g:SetCode(EVENT_ATTACK)
      g:SetReset(RESET_PHASE+PHASE_END)
      g:SetOperation(function(e2)
        local h=e2:GetHandler()
        if h:IsLocation(LOCATION_SZONE) then aux.AddPower(e2,h,-8000) end  -- [まで] ターン終了時まで
      end)
      x:GrantEffect(g)
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    else Duel.SelectTarget(tp,function(x) return x:IsSigni() and not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,1,1,nil) end
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not (tc and tc:IsRelateToEffect(e)) then return end
    if e:GetLabel()==0 then aux.AddPower(e,tc,-8000) else Duel.SendToHand(tc) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
