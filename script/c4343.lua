-- WX26-P1-083 コードライド　トロッコ
-- 【自】：このシグニがアタックしたとき、あなたのアップ状態のセンタールリグ１体をダウンしてもよい。そうした場合、このターン、次にこのシグニのアタックによってライフクロスの一番上のカードがクラッシュされた場合、そのカードのライフバーストは発動しない。
-- ライフバースト：このターン、あなたは対戦相手のルリグによってダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local lg=Duel.GetMatchingGroup(function(x) return x:IsUp() end,tp,LOCATION_LRIG,0,nil)
    if lg:GetCount()>0 and Duel.SelectYesNo(tp) then
      local lc=lg:GetFirst()
      if lc then
        Duel.Down(lc,REASON_EFFECT)
        if lc:IsDown() then
          local h=e:GetHandler()
          if h:IsLocation(LOCATION_SZONE) then
            -- [まで] このターン、次にこのシグニのアタックでクラッシュした一番上のカードのライフバーストは発動しない
            local nb=Effect.CreateEffect(h)
            nb:SetType(EFFECT_TYPE_SINGLE)
            nb:SetCode(EFFECT_NO_BURST)
            nb:SetProperty(EFFECT_FLAG_NEXT_USE)
            nb:SetReset(RESET_PHASE+PHASE_END)
            h:RegisterEffect(nb)
          end
        end
      end
    end
  end)
  c:RegisterEffect(e1)
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetOperation(function(e,tp)
    -- [の間] このターン、対戦相手のルリグによってダメージを受けない
    local nd=Effect.CreateEffect(e:GetHandler())
    nd:SetType(EFFECT_TYPE_FIELD)
    nd:SetCode(EFFECT_NO_DAMAGE)
    nd:SetTargetRange(1,0)
    nd:SetTarget(function(e2,src) return src and src:IsType(TYPE_LRIG) and src:GetControler()==1-tp end)
    nd:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(nd,tp)
  end)
  c:RegisterEffect(lb)
end
