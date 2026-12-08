-- WX26-P1-105 コードイート　ゴマアブラ
-- 【出】：あなたのトラッシュから緑のシグニを２枚まで対象とし、それらをこのシグニの下に置く。
-- 【起】《緑》《無》：ターン終了時まで、このシグニは【ランサー（このシグニの下にあるシグニと同じパワーのシグニ）】を得る。
-- 【起】《ターン１回》《コインアイコン》《コインアイコン》：あなたのエナゾーンからシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_GREEN) end,tp,LOCATION_TRASH,0,0,2,nil)
  end)
  e1:SetOperation(function(e)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    local g=Duel.GetTargets()
    if g then
      for tc in g:Iter() do
        if tc:IsLocation(LOCATION_TRASH) then Duel.PutUnder(h,tc) end
      end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetEnaCost("{G}{C}")
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SZONE) then
      -- [まで] ターン終了時まで【ランサー（このシグニの下にあるシグニと同じパワーのシグニ）】を得る
      local l=Effect.CreateEffect(h)
      l:SetType(EFFECT_TYPE_SINGLE)
      l:SetCode(EFFECT_LANCER)
      l:SetValue(function(e2,x)
        local pw=x:GetPower()
        local ug=e2:GetHandler():GetUnderGroup()
        for u in ug:Iter() do
          if u:IsSigni() and u:GetPower()==pw then return true end
        end
        return false
      end)
      l:SetReset(RESET_PHASE+PHASE_END)
      h:RegisterEffect(l)
    end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetCoinCost(2)
  e3:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_ENA,0,1,1,nil)
  end)
  e3:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsLocation(LOCATION_ENA) then Duel.SendToHand(tc,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
