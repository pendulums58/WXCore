-- WX26-P1-009 ルナティック・ナイトメア
-- ベット―《コインアイコン》《コインアイコン》《コインアイコン》 / あなたがベットしていた場合、このアーツの使用コストは《無×1》減る。
-- 以下の３つから２つまで選ぶ。
-- ①あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。
-- ②対戦相手のシグニ１体を対象とし、ターン終了時まで、それは能力を失い、それのパワーを－12000する。
-- ③このターンと次のターンの間、あなたのシグニは【シャドウ（パワー10000以下のシグニ）】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetBet(3)
  e1:SetBetCost("{B}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local ms=Duel.SelectModes(tp,0,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    local mask=0
    for _,m in ipairs(ms) do
      mask=mask|(1<<m)
      if m==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_TRASH,0,1,1,nil)
      elseif m==1 then Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,0,LOCATION_SZONE,1,1,nil) end
    end
    e:SetLabel(mask)
  end)
  e1:SetOperation(function(e,tp)
    local mask=e:GetLabel()
    local tgs=Duel.GetTargets()
    if (mask&1)~=0 then
      local tc=tgs:Filter(function(x) return x:IsLocation(LOCATION_TRASH) and x:GetControler()==tp end,nil):GetFirst()
      if tc then Duel.SendToHand(tc,REASON_EFFECT) end
    end
    if (mask&2)~=0 then
      local tc=tgs:Filter(function(x) return x:IsLocation(LOCATION_SZONE) and x:GetControler()~=tp end,nil):GetFirst()
      if tc then
        -- [まで] ターン終了時まで能力を失いパワー－12000
        local e0=Effect.CreateEffect(e:GetHandler())
        e0:SetType(EFFECT_TYPE_SINGLE)
        e0:SetCode(EFFECT_LOSE_ABILITY)
        e0:SetReset(RESET_PHASE+PHASE_END)
        tc:RegisterEffect(e0)
        aux.AddPower(e,tc,-12000)
      end
    end
    if (mask&4)~=0 then
      -- [の間] このターンと次のターンの間【シャドウ（パワー10000以下のシグニ）】を得る（FAQ 1: 後から出たシグニも得る）
      local e0=Effect.CreateEffect(e:GetHandler())
      e0:SetType(EFFECT_TYPE_FIELD)
      e0:SetCode(EFFECT_SHADOW)
      e0:SetTargetRange(LOCATION_SZONE,0)
      e0:SetTarget(function(e2,x) return x:IsSigni() end)
      e0:SetValue(function(e2,sc) return sc and sc:IsSigni() and sc:GetPower()<=10000 end)
      e0:SetReset(RESET_PHASE+PHASE_END,2)
      Duel.RegisterEffect(e0,tp)
    end
  end)
  c:RegisterEffect(e1)
end
