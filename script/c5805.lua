-- WXDi-P14-031 ママ♥カンニング
-- 【出】：数字１つを宣言する。このターン、次にこの方法で宣言した数字と同じレベルの対戦相手のシグニ１体がアタックしたとき、そのシグニをバニッシュする。
local s,id=GetID()
function s.initial_effect(c)
  -- 「次のシグニのアタック」이 아니라 선언한 레벨의 시그니가 다음에 어택했을 때(FAQ 3). 그 시그니의 「アタックしたとき」가 먼저(FAQ 2),
  -- 바니시되면 배틀·데미지는 없다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    local lv=Duel.AnnounceNumber(tp,0,5)
    -- [まで] このターン、次に
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetCode(EVENT_ATTACK)
    e1:SetCountLimit(1)
    e1:SetCondition(function(e2,tp2,eg)
      local x=eg:GetFirst()
      return x and x:IsSigni() and x:GetControler()==1-tp and x:GetLevel()==lv
    end)
    e1:SetOperation(function(e2,tp2,eg)
      local x=eg:GetFirst()
      if x and x:IsLocation(LOCATION_SZONE) then Duel.Banish(x) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e1)
end
