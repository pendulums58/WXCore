-- WX24-P3-055 翠美姫　スイボク
-- 【常】：あなたの場に《回想の階層　アン＝サード》がいるかぎり、あなたの＜美巧＞のシグニは【シャドウ（レベル３以上のシグニ）】を得る。
-- 【自】《ターン１回》：ルリグ１体がアタックしたとき、そのアタック終了時、そのアタックによってそのルリグがダメージを与えていなかった場合、あなたは【エナチャージ１】をする。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_SHADOW)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetTargetRange(LOCATION_SIGNI,0)
  e1:SetCondition(function(e) return Duel.GetMatchingGroup(function(x) return x:IsCardName(3521) end,e:GetHandlerPlayer(),LOCATION_LRIG+LOCATION_ASSIST,0,nil):GetCount()>0 end)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:IsClass(0,RACE_BIKOU) end)
  e1:SetValue(function(e,x) return x and x:IsSigni() and x:GetLevel()>=3 end)
  c:RegisterEffect(e1)
  -- 어느 쪽 루리그든(FAQ 1). 어택 자체의 데미지만 본다(FAQ 2). 이 시그니가 떠나도 「アタック終了時」는 발동(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ATTACK)
  e2:SetRange(LOCATION_SIGNI)
  e2:SetCountLimit(1)
  e2:SetCondition(function(e,tp,eg) local x=eg:GetFirst() return x and (x:IsType(TYPE_LRIG) or x:IsType(TYPE_ASSIST_LRIG)) end)
  e2:SetOperation(function(e,tp)
    local done=false
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,1))
    e1:SetCode(EVENT_ATTACK_END)
    e1:SetCondition(function() return not done end)
    e1:SetOperation(function(e2,tp2)
      done=true
      if not Duel.IsAttackDamaged() then Duel.EnaCharge(tp2,1) end
    end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
