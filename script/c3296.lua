-- WXDi-P04-035 羅輝石　アレキサンドライト
-- 【自】：あなたの他のシグニ１体が【アサシン】１つか【ランサー】１つか【ダブルクラッシュ】１つを得たとき、《赤》《無》を支払ってもよい。そうした場合、ターン終了時まで、このシグニはその能力を得る。
-- ライフバースト：どちらか１つを選ぶ。①対戦相手のアップ状態のシグニ１体を対象とし、それをバニッシュする。②カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 근사: 「得たとき」는 효과로 「ターン終了時まで…を得る」(aux.GrantKeyword)를 받았을 때. 하나씩 따로 트리거한다(FAQ 1)
  for _,code in ipairs{EFFECT_ASSASSIN,EFFECT_LANCER,EFFECT_DOUBLE_CRUSH} do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,0))
    e1:SetCode(aux.EVENT_KEYWORD_GAINED+code)
    e1:SetRange(LOCATION_SZONE)
    e1:SetCondition(function(e,tp,eg)
      local x=eg:GetFirst()
      return x~=e:GetHandler() and x:GetControler()==tp and x:IsSigni()
    end)
    e1:SetOperation(function(e,tp)
      local h=e:GetHandler()
      if not Duel.CanPayEna(tp,"{R}{C}") or not Duel.SelectYesNo(tp) or not Duel.PayEna(tp,"{R}{C}") then return end
      if h:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,h,code) end  -- [まで] ターン終了時まで
    end)
    c:RegisterEffect(e1)
  end
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))) end)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if e:GetLabel()==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsUp() end,tp,0,LOCATION_SZONE,1,1,nil) end
  end)
  e2:SetOperation(function(e,tp)
    if e:GetLabel()==1 then Duel.Draw(tp,1) return end
    aux.BanishOp(e,tp)
  end)
  c:RegisterEffect(e2)
end
